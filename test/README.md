# test

Mirrors `lib/`: `test/core/...` tests `lib/core/...`, and so on. `test/tool` tests the scripts in
`tool/`.

- `support/test_app.dart`: `pumpApp(tester, widget, {languageCode, services})` mounts a widget in
  the real app root; `testServices(...)` builds services with a fixed clock (28 December 2026,
  19:00) and a `RecordingFeedback` that lists the tokens played.
- `support/data_harness.dart`: `DataHarness.open()`, the services over an in-memory database.
- `support/domain_fixtures.dart`: short builders for trackers, entries and ids.
- `support/time_zone.dart`: `setTimeZone('EST5EDT,M3.2.0,M11.1.0')` switches the process time
  zone (Linux and macOS), for date maths across daylight-saving changes.

Widget tests for screens run in both languages: call `pumpApp` once with `'en'` and once
with `'ar'`.
