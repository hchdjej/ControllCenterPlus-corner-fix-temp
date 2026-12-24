#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export WIDTH=1080
if [[ "${1:-}" != "--use-trace" ]]; then
  python3 music.py
  ffmpeg -nostdin -v error -y -i demo.wav -c:a aac -b:a 160k music.m4a
  bash trace.sh
fi
job() {
  node --max-old-space-size=700 render.js pipe "$(($1*60))" "$(($2*60))" 2>"fin$1.log" | ffmpeg -nostdin -nostats -hide_banner -loglevel error -y -f rawvideo -pixel_format rgba -s 1080x1920 -framerate 60 -i - -an -vf 'scale=out_color_matrix=bt709:out_range=tv,format=yuv420p' -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:v libx264 -preset veryfast -crf 16 -profile:v high -level:v 4.2 -g 120 -threads 3 -filter_threads 1 "fin$1.mp4"
}
job 0 19 &
a=$!
job 19 34 &
b=$!
job 34 56 &
c=$!
wait "$a";wait "$b";wait "$c"
for x in 0 19 34;do echo "file 'fin$x.mp4'";done > finalparts.txt
ffmpeg -loglevel warning -y -f concat -safe 0 -i finalparts.txt -i music.m4a -i chapters.ffmeta -map 0:v -map 1:a -map_metadata 2 -map_chapters 2 -c:v copy -bsf:v h264_metadata=colour_primaries=1:transfer_characteristics=1:matrix_coefficients=1 -c:a copy -movflags +faststart MusicPlus-67-VongNhipVaHat-Demo.mp4
