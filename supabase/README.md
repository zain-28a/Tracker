# supabase

- `schema.sql`: everything the app needs in its project: the records with row-level security, the limits,
  the three functions the app calls, and the private bucket for pictures in notes. Run it in the SQL editor. It can
  be run again without harm.
- `test/`: `run.sh` checks it on a local PostgreSQL, with stand-ins for the parts of Supabase it uses.

## Settings of the project

- **Authentication, Email**: on. With "Confirm email" on, a new user has to open a link before signing in.
  The link leads to the *Site URL* of the project, so set that to a page that exists, or turn the
  confirmation off.
- The mail server that comes with a project is for trials and sends only a few messages an hour. For more
  users, enter an SMTP server of your own.
- **Passwords**: at least 10 characters, as the app asks. Turn on the check for leaked passwords where the
  plan has it.
- **Site URL and redirect URLs**: only pages of your own. The link that confirms an address hands a session
  to the page it leads to.
- Leave off: anonymous sign-ins, phone, and every provider that is not used. In **Data API**, expose only
  `public` (and `graphql_public` if it is there), never `private`.
- To close the app to others once the accounts exist, turn off "Allow new users to sign up".

### A forgotten password

The app can replace it with a code from an email. It is off until the project sends such codes:

1. Enter an SMTP server of your own. Without one, Supabase writes only to members of the project, and the
   free plan may not let you change the emails.
2. In the email template **Reset password**, put the code in place of the link: `{{ .Token }}`.
3. Set how long a code is good to 10 minutes, and its length to 8 if that is offered.
4. Build with `--dart-define=PASSWORD_RESET=true`; on GitHub, set the Actions variable
   `DISCILINE_PASSWORD_RESET` to `true`.

### Checking the rights

`schema.sql` runs as `postgres`, which needs these for deleting an account. All have to be true:

```sql
select has_table_privilege('postgres', 'auth.users', 'delete'),
       has_table_privilege('postgres', 'auth.users', 'select'),
       has_table_privilege('postgres', 'auth.sessions', 'select');
```

## Values for the build

The app takes the address and the **publishable** key at build time (`CloudConfig`); without them it has no
accounts and is wholly local:

```
flutter run --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

The publishable key is meant to be public. The secret key and the database password never belong in the
app or in this repository.
