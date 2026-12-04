# WANDERER — Netlify + Supabase shared application

A responsive React + TypeScript + Vite travel-discovery application. Supabase provides shared PostgreSQL data, authentication, player progress and a global leaderboard.

## Included features
- Destination discovery, search and category filters
- Adventure quests and server-validated answers
- Email/password sign-up and sign-in
- Shared player progress and points stored in PostgreSQL
- Global leaderboard
- Admin-only shared destination management
- Database Row Level Security (RLS) policies
- Starter destination and adventure records
- Netlify deployment configuration

## 1. Create your free Supabase project
1. Open https://supabase.com/dashboard and create a project on the Free plan.
2. Wait for the database to finish provisioning.
3. Open **SQL Editor → New query**.
4. Open `supabase/migrations/0001_wanderer.sql`, copy the complete SQL and run it. It creates the tables, seed data, auth profile trigger, secure quest completion function, leaderboard view and RLS policies.
5. Free-tier quotas and inactivity rules can change; check https://supabase.com/pricing before launch.

## 2. Configure authentication
1. In Supabase, open **Authentication → Providers** and ensure Email is enabled.
2. For initial testing, you may disable email confirmation in **Authentication → Settings**. For a public launch, configure email confirmation and a proper SMTP provider.
3. Open **Project Settings → API** (or the project Connect dialog) and copy the Project URL and publishable key. Older projects may show the `anon` key; that is also suitable when RLS is enabled.
4. Never put the `service_role` or secret key in the frontend.

## 3. Promote your own account to admin
1. Sign up through the app once.
2. In Supabase **SQL Editor**, run this query, replacing the email with your account email:

```sql
update public.profiles p
set role = 'admin'
from auth.users u
where p.id = u.id and u.email = 'YOUR-EMAIL@example.com';
```

Only promote trusted accounts. RLS protects destination/adventure write operations.

## 4. Deploy to Netlify
1. Push the extracted `WANDERER` folder to a GitHub repository.
2. In Netlify choose **Add new site → Import an existing project** and connect the repository.
3. Build command: `npm run build`
4. Publish directory: `dist`
5. Add these environment variables in **Site configuration → Environment variables**:
   - `VITE_SUPABASE_URL` = your Supabase Project URL
   - `VITE_SUPABASE_ANON_KEY` = your Supabase publishable key (or legacy anon key)
6. Trigger a new deploy. In Supabase **Authentication → URL Configuration**, add your Netlify site URL to allowed Site URL / Redirect URLs.

## 5. Run locally
```bash
npm install
cp .env.example .env.local
# Edit .env.local with your Supabase URL and publishable/anon key
npm run dev
```

## Data and security notes
- Supabase is the shared source for destination catalogue, user profiles, quest completions and leaderboard.
- Quest answers are stored in a table with no browser read grants. The app submits answers to a PostgreSQL function that validates them and awards points once per user/quest.
- Row Level Security is enabled on exposed tables. The browser uses only the publishable/anon key. Never expose service-role keys.
- The initial admin panel manages destinations. Full quest authoring, moderation and audit logging are future enhancements.
- The starter answer check is a simple case-insensitive exact match. Add aliases, rate limiting, GPS proof, anti-cheat and moderation before running cash-value competitions or redeemable prizes.
- Supabase Free is a limited free tier, not unlimited production hosting. Free projects may pause after inactivity and do not include automatic backups. Export/back up important data yourself.
- Netlify hosting and Supabase database have separate quotas. A custom domain may have a separate registrar cost.
- Existing browser localStorage keys retain their earlier `explorequest.*` prefix intentionally so a rebrand does not erase locally saved prototype progress.

## Database objects
- `profiles` — account display name and role
- `destinations` — shared destination catalogue
- `adventures` — public quest description and hint
- `quest_answers` — private answer key table
- `quest_completions` — per-user completed quests and points
- `leaderboard` — shared leaderboard view
- `complete_quest()` — server-side answer validation and one-time award
