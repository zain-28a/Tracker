# core/settings

The user's settings and the controller that holds them.

- `app_settings.dart`: `AppSettings` (language, day start hour, haptics, sounds, glass quality,
  the mark of the open tab, motion, recent tracker icons), `BarIndicator`, `GlassChoice`, `GlassQuality`, `copyWith`, `toMap` / `fromMap`, `logicalDay`.
- `settings_controller.dart`: `SettingsController` (a `ValueListenable<AppSettings>` with
  `update` and `load`), the `SettingsStore` interface the data layer implements, and
  `MemorySettingsStore`.

Read settings in a widget with `AppScope.settingsOf(context)`; change them with
`AppScope.of(context).settings.update((s) => s.copyWith(...))`.
