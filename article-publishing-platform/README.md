# Article Publishing Platform
Status: database layer, upload validation, and CI are done. The Next.js app (auth pages, submission form, dashboards) is NOT built yet.
Setup so far: create a Supabase project, run `supabase/migrations/0001_schema.sql` in the SQL editor, copy `.env.example` to `.env.local`, then `npm test`.
To make yourself admin: `insert into public.admin (email) values ('you@example.com');`
