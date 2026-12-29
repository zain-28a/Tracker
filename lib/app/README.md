# app

The root of the app and the scope that carries its services.

- `app.dart`: `DiscilineApp`, the root widget (scope, locale, theme, motion policy, the glass of sheets
  and toasts, the undo toast host, shell).
- `app_scope.dart`: `AppServices` (clock, feedback, settings, glass quality, repositories, ids, the data
  services with `tasks`, `appointments`, `notes` and `noteFolders`, the 30-day purge, `logicalDay`, `today`) and `AppScope` (`AppScope.of(context)`, `AppScope.settingsOf(context)`).
- `app_scroll_behavior.dart`: `AppScrollBehavior`, bouncing scroll with no glow on every platform.
- `bootstrap.dart`: `bootstrap()`, where the service implementations are chosen.

`lib/main.dart` only initialises the binding, sets the system bars and runs `DiscilineApp`.
