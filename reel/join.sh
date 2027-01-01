#!/usr/bin/env bash
# Frames and sound to one file: join.sh <folder of frames> <sound.wav> <out.mp4>
# A little grain keeps the glow from showing steps; the sound ends at the usual -14 LUFS.
set -euo pipefail
shape='acompressor=threshold=-20dB:ratio=1.8:attack=18:release=240'
loud=$(ffmpeg -hide_banner -nostats -i "$2" -af "$shape,loudnorm=I=-14:TP=-1.2:LRA=14:print_format=summary" -f null - 2>&1 | awk '/Input Integrated/{print $3}')
gain=$(awk "BEGIN{print -14 - ($loud)}")
ffmpeg -y -hide_banner -loglevel error -framerate 60 -i "$1/%05d.jpg" -i "$2" \
  -vf "scale=in_range=full:out_range=tv:out_color_matrix=bt709,noise=alls=2:allf=t,format=yuv420p" \
  -af "$shape,volume=${gain}dB,alimiter=limit=0.87:level=false:attack=3:release=80" \
  -c:v libx264 -preset medium -crf 17 -profile:v high -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
  -c:a aac -b:a 256k -ar 48000 -movflags +faststart -shortest "$3"
