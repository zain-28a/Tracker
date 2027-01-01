# Disciline

![Disciline app screens](https://raw.githubusercontent.com/zain-28a/zain-28a/main/assets/projects/disciline.png)

**[Presentation](https://zain-28a.github.io/disciline/)** · All rights reserved, see [LICENSE](LICENSE).

A personal tracker: you define your own trackers, log entries, run timers (several at once) and see
how consistent you are. It also has tasks, appointments, notes with drawings and pictures, and
written reports and a weekly review. Flutter, one codebase for Android, iOS and the web (the laptop
version). All data is kept on the device and works offline. Signing in to an account also keeps it in the
cloud and syncs it between devices; a build without a cloud project has no accounts.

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
flutter test --enable-impeller test/ui/glass/glass_render_test.dart   # the real glass shader
```

## Where things are

- `ARCHITECTURE.md`: the layers, how data flows and the rules that shape the code.
- `docs/build-spec.md`, `docs/stage2-spec.md`: what each stage builds.
- `docs/screenshots`: how it looks.
- `docs/decisions.md`: the owner's decisions. They override everything else.
- `docs/sync-design.md`: how devices are brought together, and what is still open.
- `docs/security.md`: what is protected against what, what is not, and what the owner may choose.
- `supabase`: the cloud project: its schema, its settings and the values a build needs.
- `docs/contracts.md`: the public Dart APIs, layer by layer; `docs/contracts-*.md` for the screens
  and the insights, reports and ink.
- `lib/app`: the root widget and the scope that carries the services.
- `lib/core`: theme tokens, motion, haptic feedback, time, settings, shared strings.
- `lib/ui`: shared widgets: glass, depth, controls, sheets, charts, navigation, ink, timeline.
- `lib/domain`: models, scoring, timer, export formats. Pure Dart.
- `lib/data`: repositories and the services that change them.
- `lib/features`: one folder per screen.
- `lib/l10n`: generated strings. Edit the fragments instead; see `lib/l10n/README.md`.
- `shaders`: the liquid glass shader.
- `tool`: developer scripts.
- `presentation`: the interactive presentation, a web page of its own.
- `reel`: a half-minute film of the app and the pictures of its launch, drawn and sounded by code; see
  `reel/render.sh`.
- `prototypes`, `design`, `reports`: the approved mock, the logo and sketch, the research.
