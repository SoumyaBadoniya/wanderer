-- ExploreQuest shared database schema for Supabase (PostgreSQL)
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'Explorer',
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now()
);

create table if not exists public.destinations (
  id uuid primary key default gen_random_uuid(),
  slug text unique not null,
  name text not null,
  state text not null,
  category text not null,
  description text not null,
  emoji text not null default '📍',
  rating numeric(2,1) not null default 4.5 check (rating between 0 and 5),
  tags text[] not null default '{}',
  created_at timestamptz not null default now()
);

create table if not exists public.adventures (
  id uuid primary key default gen_random_uuid(),
  slug text unique not null,
  title text not null,
  destination_slug text not null references public.destinations(slug) on delete cascade,
  level text not null default 'Easy',
  duration text not null default '1 hour',
  points integer not null default 100 check (points between 1 and 10000),
  description text not null,
  challenge text not null,
  hint text not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.quest_answers (
  adventure_slug text primary key references public.adventures(slug) on delete cascade,
  answer text not null
);

create table if not exists public.quest_completions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  adventure_slug text not null references public.adventures(slug) on delete cascade,
  points_awarded integer not null,
  completed_at timestamptz not null default now(),
  unique(user_id, adventure_slug)
);

create index if not exists quest_completions_user_idx on public.quest_completions(user_id);
create index if not exists quest_completions_points_idx on public.quest_completions(points_awarded);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(nullif(new.raw_user_meta_data->>'display_name',''), split_part(new.email,'@',1), 'Explorer'))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles where id = (select auth.uid()) and role = 'admin');
$$;

-- Validate the answer and award points on the server. A user can complete each quest once.
create or replace function public.complete_quest(p_adventure_slug text, p_answer text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare v_adventure public.adventures%rowtype; v_answer text; v_inserted integer;
begin
  if auth.uid() is null then raise exception 'Please sign in first'; end if;
  select * into v_adventure from public.adventures where slug = p_adventure_slug and active = true;
  if not found then raise exception 'Quest not found'; end if;
  select answer into v_answer from public.quest_answers where adventure_slug = v_adventure.slug;
  if v_answer is null then raise exception 'Quest answer is not configured'; end if;
  if lower(trim(p_answer)) <> lower(trim(v_answer)) then
    return jsonb_build_object('correct', false, 'message', 'That answer is not correct yet. Try again or use the hint.');
  end if;
  insert into public.quest_completions(user_id, adventure_slug, points_awarded)
  values (auth.uid(), v_adventure.slug, v_adventure.points)
  on conflict (user_id, adventure_slug) do nothing;
  get diagnostics v_inserted = row_count;
  return jsonb_build_object('correct', true, 'already_completed', v_inserted = 0,
    'points_awarded', case when v_inserted = 1 then v_adventure.points else 0 end,
    'message', case when v_inserted = 1 then 'Quest completed! Points added.' else 'You have already completed this quest.' end);
end;
$$;
revoke all on function public.complete_quest(text,text) from public;
grant execute on function public.complete_quest(text,text) to authenticated;

alter table public.profiles enable row level security;
alter table public.destinations enable row level security;
alter table public.adventures enable row level security;
alter table public.quest_completions enable row level security;
alter table public.quest_answers enable row level security;

drop policy if exists "Profiles readable by everyone" on public.profiles;
create policy "Profiles readable by everyone" on public.profiles for select using (true);
drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile" on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "Destinations public read" on public.destinations;
create policy "Destinations public read" on public.destinations for select using (true);
drop policy if exists "Admins manage destinations" on public.destinations;
create policy "Admins manage destinations" on public.destinations for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Active adventures public read" on public.adventures;
create policy "Active adventures public read" on public.adventures for select using (active = true or public.is_admin());
drop policy if exists "Admins manage adventures" on public.adventures;
create policy "Admins manage adventures" on public.adventures for all to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "Completions public leaderboard read" on public.quest_completions;
create policy "Completions public leaderboard read" on public.quest_completions for select using (true);
-- No direct client insert/update/delete: completion must go through complete_quest RPC.

grant usage on schema public to anon, authenticated;
grant select on public.destinations, public.adventures, public.profiles, public.quest_completions to anon, authenticated;
revoke all on public.quest_answers from anon, authenticated;
grant insert, update, delete on public.destinations, public.adventures to authenticated;
grant update (display_name) on public.profiles to authenticated;

INSERT INTO public.destinations (id,slug,name,state,category,description,emoji,rating,tags) VALUES
('0009ac14-df5c-8424-35e1-905cbff04239','pune','Pune','Maharashtra','Heritage & Culture','Explore forts, old-city lanes, gardens and a lively food scene.','🏰',4.8,ARRAY['Forts','Food','Culture']::text[]),
('edd75271-2eb0-e208-9797-413723463531','jaipur','Jaipur','Rajasthan','Royal Heritage','Discover pink-hued streets, grand forts, colourful bazaars and local crafts.','🕌',4.9,ARRAY['Palaces','Markets','Photography']::text[]),
('e16b5217-b914-f525-7352-0276064c17fb','goa','Goa','Goa','Beaches & Nature','Find quiet beaches, Portuguese-era neighbourhoods and coastal trails.','🏖️',4.7,ARRAY['Beach','Nature','Food']::text[]),
('e01454e6-6d84-9dfe-d602-0b66e091a298','hampi','Hampi','Karnataka','Ancient Wonders','Walk through a surreal landscape of boulders, temples and ruins.','🛕',4.9,ARRAY['History','Temples','Adventure']::text[]),
('218d9c6e-41a9-8b40-1ca7-fefecc585d77','udaipur','Udaipur','Rajasthan','Lakes & Romance','Enjoy lakeside views, historic architecture and sunset boat rides.','🌅',4.8,ARRAY['Lakes','Heritage','Relax']::text[]),
('f2f5aba0-3f0e-316b-8243-0eeb9931acab','rishikesh','Rishikesh','Uttarakhand','Adventure & Wellness','Experience riverfront walks, mountain air, rafting and yoga culture.','🧗',4.8,ARRAY['Adventure','River','Wellness']::text[])
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.adventures (id,slug,title,destination_slug,level,duration,points,description,challenge,hint) VALUES
('b6dd9883-6685-4106-da5f-9227dd3a1cde','pune-fort-trail','The Fort Explorer','pune','Easy','2–3 hours',250,'Solve clues inspired by Pune''s historic gateways and fort stories.','Which historic fort is closely associated with Chhatrapati Shivaji Maharaj and overlooks Pune?','Its name translates roughly to Lion Fort.'),
('278a9269-bbbc-fac5-9354-2cf8c6b23090','jaipur-colour-hunt','Pink City Colour Hunt','jaipur','Easy','1–2 hours',200,'Spot details, patterns and stories hidden in Jaipur''s old city.','What is the dominant colour associated with Jaipur''s historic old city?','It gives the city its famous nickname.'),
('0347c082-99db-a0e5-5ccc-e80d13009214','hampi-stone-stories','Stones Tell Stories','hampi','Moderate','3 hours',350,'Decode clues from the monumental landscape of the Vijayanagara Empire.','Which empire built the historic capital whose ruins are found at Hampi?','The empire shares its name with the capital city.'),
('dbb4b375-acd1-c748-66d6-b1207f61fe56','goa-coastal-quest','Coastal Discovery','goa','Easy','1–2 hours',180,'A relaxed coastal quest to discover Goa''s layered history.','Which European power ruled Goa until 1961?','The language is still visible in some Goan surnames and architecture.')
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.quest_answers (adventure_slug,answer) VALUES
('pune-fort-trail','Sinhagad'),
('jaipur-colour-hunt','Pink'),
('hampi-stone-stories','Vijayanagara'),
('goa-coastal-quest','Portugal')
ON CONFLICT (adventure_slug) DO NOTHING;

create or replace view public.leaderboard
with (security_invoker = true) as
select p.id as user_id, p.display_name,
       coalesce(sum(q.points_awarded),0)::bigint as points,
       count(q.id)::bigint as quests_completed
from public.profiles p
left join public.quest_completions q on q.user_id = p.id
group by p.id, p.display_name;
grant select on public.leaderboard to anon, authenticated;
