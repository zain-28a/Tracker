#!/bin/sh
# Compiles the app's own rules (engine/bridge.dart) to assets/engine.js for the presentation.
# Needs the Flutter SDK's `dart` on the PATH and `flutter pub get` done once in the repository.
# Run it again when the parser, the scoring or the reports in lib/domain change.
set -e
cd "$(dirname "$0")/.."
dart compile js -O2 --no-source-maps -o presentation/assets/engine.js presentation/engine/bridge.dart
# A list of inputs that only build systems read.
rm -f presentation/assets/engine.js.deps
