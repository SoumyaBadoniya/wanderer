# ExploreQuest — Netlify + Supabase shared starter

A responsive React + TypeScript + Vite application with a shared PostgreSQL database and authentication powered by Supabase.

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
1. Open https://supabase.com/dashboard and create an account/project.
2. Select the Free plan. Current published free quotas include 500 MB database size, 50,000 monthly active users, 5 GB egress and 1 GB file storage. Free projects may pause after one week of inactivity; limits and plan rules can change. Check https://supabase.com/pricing before launch.
3. Wait for the database to finish provisioning.
4. Open **SQL Editor → New query**.
5. Open `supabase/migrations/0001_explorequest.sql` from this project, copy the complete SQL and run it in the SQL Editor. It creates the tables, seed data, auth profile trigger, secure quest completion function, leaderboard view and RLS policies.

## 2. Configure authentication
1. In Supabase, open **Authentication → Providers** and ensure Email is enabled.
2. For initial testing, you may disable email confirmation in **Authentication → Settings**. For a public launch, configure email confirmation and a proper SMTP provider rather than relying on default test email limits.
3. Open **Project Settings → API** (or the project Connect dialog) and copy the Project URL and the publishable key. Older projects may show the `anon` key; that is also suitable for browser use when RLS is enabled.
4. Never put the `service_role` or secret key in the frontend.

## 3. Promote your own account to admin
1. Sign up through the deployed app once.
2. In Supabase **SQL Editor**, run this query, replacing the email with your own account email:

```sql
update public.profiles p
set role = 'admin'
from auth.users u
where p.id = u.id and u.email = 'YOUR-EMAIL@example.com';
```

Only promote trusted accounts. The browser key cannot change the role because the client has update permission only for `display_name`; RLS protects destination/adventure write operations.

## 4. Deploy to Netlify
1. Push the extracted project to a GitHub repository.
2. In Netlify choose **Add new site → Import an existing project** and connect the repository.
3. Build command: `npm run build`
4. Publish directory: `dist`
5. In **Site configuration → Environment variables**, add:
   - `VITE_SUPABASE_URL` = your Supabase Project URL
   - `VITE_SUPABASE_ANON_KEY` = your Supabase publishable key (or legacy anon key)
6. Trigger a new deploy after adding variables.
7. In Supabase **Authentication → URL Configuration**, add your Netlify site URL to the allowed Site URL / Redirect URLs.

## 5. Run locally
```bash
npm install
cp .env.example .env.local
# Edit .env.local with your Supabase URL and publishable/anon key
npm run dev
```

## Data/security notes
- The Supabase database is the shared source for destination catalogue, user profiles, quest completions and leaderboard.
- Quest answers are kept in a table with no browser read grants. The app submits answers to a PostgreSQL function that validates them and awards points once per user/quest. Do not move answer keys into public JSON in production.
- Row Level Security is enabled on exposed tables. The browser uses only the publishable/anon key. Never expose service-role keys.
- The initial admin panel manages destinations. Adventure authoring can be managed in Supabase SQL editor for this starter; a full quest editor, moderation and audit log are future additions.
- The starter answer check is a simple case-insensitive exact match. Add aliases, rate limiting, GPS proof, anti-cheat and moderation before running cash-value competitions or redeemable prizes.
- Supabase Free is a limited free tier, not a guarantee of unlimited free production service. Free projects can pause after inactivity and do not include automatic backups. Export/back up important data yourself.
- Netlify hosting and Supabase database have separate quotas. A custom domain may have a separate registrar cost.

## Database objects
- `profiles` — account display name and role
- `destinations` — shared destination catalogue
- `adventures` — public quest description and hint
- `quest_answers` — private answer key table
- `quest_completions` — per-user completed quests and points
- `leaderboard` — shared leaderboard view
- `complete_quest()` — server-side answer validation and one-time award
