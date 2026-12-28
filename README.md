# Disciline

A personal tracker: you define your own trackers, log entries, run timers and see how consistent
you are. Flutter, one codebase for Android, iOS and the web (the laptop version). All data stays
on the device.

## Run

```
flutter pub get
flutter run                    # a device or Chrome
flutter build web --release    # the laptop version, in build/web
```

## Checks

```
flutter analyze
flutter test
```

## Where things are

- `docs/build-spec.md`: what is being built in this stage.
- `docs/decisions.md`: the owner's decisions. They override everything else.
- `docs/contracts.md`: the public Dart APIs, layer by layer.
- `lib/app`: the root widget and the scope that carries the services.
- `lib/core`: theme tokens, motion, haptic feedback, time, settings, shared strings.
- `lib/ui`: shared widgets: glass, depth, controls, sheets, charts.
- `lib/data`: repositories.
- `lib/features`: one folder per screen.
- `lib/l10n`: generated strings. Edit the fragments instead; see `lib/l10n/README.md`.
- `shaders`: the liquid glass shader.
- `tool`: developer scripts.
- `prototypes`, `design`, `reports`: the approved mock, the logo and sketch, the research.
