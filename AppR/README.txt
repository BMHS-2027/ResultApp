SUPABASE
1. Create a project at supabase.com.
2. SQL Editor: paste all of schema.sql and Run (once, on a new project).
3. For easy testing, under Authentication > Sign In / Providers > Email, turn off "Confirm email".
4. Copy the Project URL and publishable key (Connect button) into site/config.js.
NETLIFY
5. Open app.netlify.com/drop and drag the "site" folder onto it.
ADMIN
6. On your live site, sign up with your own email and code ADMIN.
7. In the SQL Editor run (with your email):
   update profiles set is_admin = true where id = (select id from auth.users where email = 'you@example.com');
8. Log in, add classes, then assign teachers after they sign up.
