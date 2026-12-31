#!/usr/bin/env bash
# Takes the pictures of the real app again: presentation/assets/screens/*.webp.
# Run from the root of the repository. Needs Flutter, Node with Playwright, Python with Pillow.
#
# capture_app.dart runs the app on made-up data at a chosen minute. It is built in a
# temporary copy, so that nothing in the project changes; capture.mjs photographs it.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
port=${PORT:-8101}
work=$(mktemp -d)
server=
trap '[ -z "$server" ] || kill "$server"; rm -rf "$work"' EXIT

mkdir "$work/app" "$work/shots"
(cd "$root" && git ls-files -z --cached --others --exclude-standard | tar -c --null -T - --ignore-failed-read) \
  | tar -x -C "$work/app"
(cd "$work/app" && flutter pub get &&
  flutter build web --release --no-web-resources-cdn \
    -t presentation/capture/capture_app.dart --output "$work/web")

python3 -m http.server "$port" --bind 127.0.0.1 --directory "$work/web" > "$work/server.log" 2>&1 &
server=$!
sleep 1
NODE_PATH=${NODE_PATH:-$(npm root -g)} \
  node "$root/presentation/capture/capture.mjs" "http://127.0.0.1:$port" "$work/shots"

python3 - "$work/shots" "$root/presentation/assets/screens" <<'PY'
import pathlib, sys
from PIL import Image

shots, screens = map(pathlib.Path, sys.argv[1:])
screens.mkdir(parents=True, exist_ok=True)
for shot in sorted(shots.glob('*.png')):
    Image.open(shot).convert('RGB').save(screens / f'{shot.stem}.webp', quality=86, method=6)
PY
