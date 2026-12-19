#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./bin/ffmpeg -nostdin -hide_banner -nostats -loglevel info -i public/core.mp4 -i public/portal.mp4 -i public/tunnel.mp4 -i public/coast.mp4 -i checks/afterglow.mp4 -i public/score.wav \
-filter_complex '[0:v][1:v][2:v][3:v][4:v]concat=n=5:v=1:a=0,settb=1/60,setpts=N,setsar=1[v]' -map '[v]' -map 5:a:0 -r 60 -c:v libx264 -preset medium -profile:v high -level:v 4.2 -crf 17 -maxrate 54M -bufsize 61M -threads 7 -pix_fmt yuv420p -g 120 -color_primaries bt709 -colorspace bt709 -color_trc bt709 \
-c:a aac -ar 48000 -b:a 320k -movflags +faststart -metadata title='相变 · PHASE SHIFT' -metadata comment='An original 44-second audiovisual film' -y "${1:-Phase-Shift.mp4}"
