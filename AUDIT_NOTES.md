# WANDERER source audit notes

## Change made
- Hardened initial catalogue loading: if Supabase is configured but either catalogue query fails, the app now loads the bundled JSON seed catalogue rather than leaving the Discover and Adventures screens empty. A user-visible notice explains that the shared catalogue is unavailable.
- Added an unmount guard to avoid setting React state after the initial catalogue-loading effect has been cleaned up.

## Verification limits
- The deployed Netlify URL could not be opened by the available web inspection service during this run.
- The source ZIPs recovered from the project library were audited; they may not be byte-for-byte identical to the source currently deployed on Netlify.
- A production build could not be run because dependencies are not present locally and the package registry is unreachable from this environment.
- This is a source-level reliability fix, not confirmation that the live deployment has been reproduced or fully regression-tested.

## Deployment
- Deploy the contents of the `WANDERER` folder using the existing Netlify build command `npm run build` and publish directory `dist`.
- Keep `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` configured for shared accounts and leaderboard features.
- Apply `supabase/migrations/0001_wanderer.sql` in the Supabase SQL Editor if the shared schema has not yet been installed.
