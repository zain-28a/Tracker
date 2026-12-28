# data

Repositories behind interfaces; the implementation is sembast (IO on devices, `sembast_web` on
the web).

- `repositories.dart`: `Repositories`, the set of repositories carried by `AppScope`, and
  `DetachedRepositories`, the storage-less stand-in used at boot and in widget tests.

The data layer adds one getter per repository to `Repositories`, the sembast implementation, and
a `SettingsStore` (see `lib/core/settings`) so settings survive a restart.
