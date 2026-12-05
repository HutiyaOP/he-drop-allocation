# Hutiyan Esports Drop Allocation — setup

This is a shareable multi-map website scaffold. It uses Supabase for shared storage and atomic allocation, and can be hosted on Vercel or Netlify.

## What's included
- Team access by registered Team ID.
- Four maps: Erangel, Miramar, Sanhok and Vikendi.
- One unique drop per team per map; no duplicate location per map.
- Separate admin login and dashboard.
- Admin can register team IDs and release a claim.
- All visitors see the latest claimed locations after refresh.

## 1. Create the database
1. Create a project at https://supabase.com.
2. Open **SQL Editor → New query**.
3. Paste all of `schema.sql` and run it.
4. In **Project Settings → API**, copy the Project URL and `anon` / publishable key.
5. Paste both into `config.js`. Do not use the `service_role` key.

## 2. Create your admin login
1. In Supabase, open **Authentication → Users → Add user**.
2. Create your HE admin email/password.
3. Copy that user's UUID.
4. In SQL Editor run: `insert into public.admins(user_id) values ('YOUR-USER-UUID');`

Only UUIDs in `public.admins` can access the admin dashboard or release claims.

## 3. Register teams
1. Open the website and choose **Admin panel**.
2. Sign in with the admin email/password.
3. Add each registered team with a unique Team ID and team name.
4. Share the website URL with teams. Send each team its own Team ID privately.

## 4. Publish the website
### Vercel (simple static deployment)
1. Create a GitHub repository and upload `index.html` and `config.js`.
2. Import that repository at https://vercel.com/new.
3. Framework preset: **Other**. Build command: leave blank. Output directory: `.`.
4. Deploy. Your public URL can be shared in WhatsApp/Discord.
5. For future edits, update the files in GitHub and redeploy.

You can also drag the folder into a static hosting provider that supports static sites.

## Important security / operational notes
- Team IDs act like access codes. Send them privately; use random, hard-to-guess IDs, not team names.
- The public website uses the Supabase anon key, which is intended to be public. Never expose the service_role key.
- The SQL RPC performs the claim as one atomic insert. Database uniqueness constraints stop race-condition duplicate claims.
- The included location lists are editable examples, not a certified full in-game POI database. Check and adjust them to match your tournament map rules.
- This first version has one shared allocation pool. If you run separate rounds/events, the database should be extended with an event or match ID so claims do not carry over between events.
- Team IDs should be unique and case-insensitive during lookup. Keep a private backup of registered team IDs.
