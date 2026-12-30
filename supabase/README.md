# supabase

- `schema.sql`: everything the app needs in its project: the records with row-level security, the two
  functions the app calls, and the private bucket for pictures in notes. Run it in the SQL editor. It can
  be run again without harm.
- `test/`: `run.sh` checks it on a local PostgreSQL, with stand-ins for the parts of Supabase it uses.

## Settings of the project

- **Authentication, Email**: on. With "Confirm email" on, a new user has to open a link before signing in.
  The link leads to the *Site URL* of the project, so set that to a page that exists, or turn the
  confirmation off.
- The mail server that comes with a project is for trials and sends only a few messages an hour. For more
  users, enter an SMTP server of your own.
- To close the app to others once the accounts exist, turn off "Allow new users to sign up".

## Values for the build

The app takes the address and the **publishable** key at build time (`CloudConfig`); without them it has no
accounts and is wholly local:

```
flutter run --dart-define=SUPABASE_URL=https://<ref>.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

The publishable key is meant to be public. The secret key and the database password never belong in the
app or in this repository.
