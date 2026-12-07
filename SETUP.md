# Hutiyan Esports Drop Allocation — upgraded website

## What's included
- Public Team website at `/` (no admin tab or admin login link).
- Private Admin website at `/admin/`.
- Public selected-drop list showing Map, Team Name and Drop Location. Team IDs are never shown.
- Public page refreshes allocation data automatically every 20 seconds and has a manual refresh button.
- Only Erangel and Miramar are enabled initially. Sanhok and Vikendi remain saved and can be enabled later.
- Admin dashboard: register/edit/delete teams, enable/disable maps, add/rename/delete locations, view/release allocations, and dashboard counts.
- Existing Supabase teams, admins and allocations are preserved by the migration.

## IMPORTANT — one-time database upgrade
1. Open your existing Supabase project.
2. Open **SQL Editor**.
3. Choose **New query**.
4. Open `upgrade.sql`, copy its entire contents, paste into the SQL editor and click **Run**.
5. It should finish successfully. This migration does not drop or truncate your existing tables.

Do NOT run the old `schema.sql` again. Do NOT delete or recreate your Supabase project.

## Deploy to your existing Vercel project
1. Upload/replace the files in your existing GitHub repository with the contents of this folder:
   - `index.html`
   - `config.js` (keep your current working URL and publishable key)
   - `upgrade.sql`
   - `SETUP.md`
   - the `admin` folder containing `index.html`
2. Commit the changes to the `main` branch. Vercel should redeploy automatically.
3. Team link: your existing Vercel domain (for example `https://your-project.vercel.app/`).
4. Admin link: your existing Vercel domain followed by `/admin/` (for example `https://your-project.vercel.app/admin/`).

## Admin security
- The Admin page is not linked from the public Team page.
- Admin login still uses Supabase Auth.
- Database management access is restricted by Row Level Security to user IDs listed in `public.admins`.
- Keep your admin password private. Never put a Supabase `service_role` or secret key in `config.js`.
- The publishable/anon key in `config.js` is designed to be public.

## Notes
- Disabling a map hides it from team selection and the public selected-drop list, but does not delete its locations or existing allocations.
- Deleting a team also deletes its allocations (the existing database foreign key uses ON DELETE CASCADE).
- A claimed location cannot be deleted from the Admin page until its allocation is released.
- Renaming a team updates its name in the selected-drop list and allocation records.
- Renaming a claimed location is not recommended while teams are actively selecting; check current allocations first.
