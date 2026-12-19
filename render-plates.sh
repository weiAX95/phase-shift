#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p public checks
render(){
  local clip=$1 start=$2 count=$3 sample=$4 shutter=$5
  ./bin/film "$clip" "$start" 1920 - "$sample" "$count" "$shutter" 60 2>"checks/$clip-render.log" | ./bin/ffmpeg -hide_banner -loglevel warning -f rawvideo -vcodec rawvideo -pix_fmt rgba -s 1920x1080 -r 60 -i - -an -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" -c:v libx264 -crf 12 -preset veryfast -threads 6 -g 30 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -movflags +faststart -y "checks/$clip-temp.mp4"
  mv "checks/$clip-temp.mp4" "public/$clip.mp4"
  tail -1 "checks/$clip-render.log"
}
case "$1" in
 core) render core 0 600 9 .66;;
 portal) render portal 10 600 11 .66;;
 tunnel) render tunnel 20 480 21 .58;;
 coast) render coast 28 600 5 .54;;
 end) render end 38 360 4 .57;;
esac
