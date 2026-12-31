#!/usr/bin/env bash
# Renders the reel: reel/render.sh <out.mp4>, in English with REEL_LANG=en. Needs Node with Playwright, ffmpeg, and Python with
# numpy and scipy (name another Python in $PYTHON). About three minutes on four cores.
set -euo pipefail
out=$(realpath -m "$1")
cd "$(dirname "$0")/.."
work=$(mktemp -d)
python3 -m http.server 8377 --bind 127.0.0.1 > /dev/null 2>&1 &
server=$!
trap 'kill $server; rm -rf "$work"' EXIT
sleep 1
export NODE_PATH=${NODE_PATH:-$(npm root -g)}
jobs=()
for part in 0 1 2; do node reel/render.mjs http://127.0.0.1:8377 "$work" 60 $part 3 & jobs+=($!); done
for job in "${jobs[@]}"; do wait "$job"; done
"${PYTHON:-python3}" reel/sound.py "$work/sound.wav"
bash reel/join.sh "$work" "$work/sound.wav" "$out"
