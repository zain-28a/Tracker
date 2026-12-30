# data/cloud

The cloud service, Supabase, over its plain HTTP interfaces.

- `cloud_config.dart`: the project's address and publishable key, given at build time.
- `supabase_auth.dart`: accounts by email and password; holds, renews and keeps the session.
- `cloud_session.dart`: the session and where it is kept, outside the database.
- `supabase_remote_store.dart`: the `RemoteStore` of the sync, on the functions of `supabase/schema.sql`.
- `cloud_exception.dart`: what can go wrong, as far as the user can act on it.
