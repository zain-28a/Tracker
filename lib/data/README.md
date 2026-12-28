# data

Everything that is stored, behind interfaces. The implementation is sembast: a file on devices,
IndexedDB on the web, memory in tests.

- `repositories.dart`: the interfaces (`TrackerRepository`, `EntryRepository`,
  `CategoryRepository`, `TimerRepository`, `SettingsRepository`) and `Repositories`, the set that
  `AppScope` carries. Live reads are streams; one-off reads are futures.
- `detached_repositories.dart`: `DetachedRepositories`, storage-less, for widget tests.
- `sembast/`: the implementation. `SembastRepositories.open()` and `.inMemory()`.
- `services/`: the use cases. Screens write through these, never straight to a repository.
