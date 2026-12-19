#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
 echo "Use an Apple silicon Mac for this Metal project." >&2
 exit 1
fi
mkdir -p checks bin public
if [[ ! -x node_modules/.bin/remotion ]];then
 npm ci --no-fund --no-audit
fi
ln -sfn ../node_modules/@ffmpeg-installer/darwin-arm64/ffmpeg bin/ffmpeg
ln -sfn ../node_modules/@ffprobe-installer/darwin-arm64/ffprobe bin/ffprobe
bash build.sh
for clip in core portal tunnel coast end; do
 if [[ ! -s public/$clip.mp4 || shaders/$clip.metal -nt public/$clip.mp4 || shaders/post.metal -nt public/$clip.mp4 || engine.m -nt public/$clip.mp4 ]]; then
   echo "Rendering $clip"
   bash render-plates.sh "$clip"
 fi
done
bash title.sh
bash encode.sh Phase-Shift.mp4
