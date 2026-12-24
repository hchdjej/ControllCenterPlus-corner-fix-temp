#!/usr/bin/env bash
# Use installed g++, Python (Pillow, NumPy, SciPy) and FFmpeg. Set FONT_ROOT
# to a directory containing inter, manrope and dm-mono subdirectories.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
src="$(cd "$here/../.." && pwd)"
dest="$(realpath -m "${1:-Glow50.mp4}")"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
ln -s "$src" "$tmp/edition"
mkdir "$tmp/run"
cd "$tmp/run"
cp "$here"/{plates.py,music.py,animation.cpp} "$here/../Glow48/render.cpp" .
export OPENBLAS_NUM_THREADS=1
g++ -std=c++17 -O3 -march=native -fopenmp animation.cpp -o animate
python3 -B plates.py
python3 -B music.py
cat > chapters.ffmeta <<'META'
;FFMETADATA1
title=ControllCenter Plus • Viền sáng 1×1
comment=Mô phỏng thao tác vuốt • 1.2.6-50
[CHAPTER]
TIMEBASE=1/1000
START=0
END=2500
title=Bảy kiểu viền 1×1
[CHAPTER]
TIMEBASE=1/1000
START=2500
END=7500
title=Vuốt nhanh
[CHAPTER]
TIMEBASE=1/1000
START=7500
END=12500
title=Giữ giữa chừng
[CHAPTER]
TIMEBASE=1/1000
START=12500
END=16000
title=Đổi hướng vuốt
[CHAPTER]
TIMEBASE=1/1000
START=16000
END=20000
title=Đóng rồi mở lại
META
./animate | ffmpeg -nostdin -y -hide_banner -loglevel warning -stats -stats_period 5 -f rawvideo -pix_fmt rgb24 -s 1080x1920 -r 60 -i pipe:0 -i score.wav -f ffmetadata -i chapters.ffmeta -map 0:v:0 -map 1:a:0 -map_metadata 2 -map_chapters 2 -vf 'scale=in_range=full:out_range=tv:out_color_matrix=bt709:flags=accurate_rnd+full_chroma_int,format=yuv420p' -color_primaries bt709 -colorspace bt709 -color_trc bt709 -color_range tv -movflags +faststart -c:v libx264 -threads 5 -filter_threads 2 -preset fast -profile:v high -level:v 4.2 -crf 15 -maxrate 16M -bufsize 28M -g 120 -force_key_frames '0,2.5,7.5,12.5,16' -x264-params 'aq-mode=3:aq-strength=0.72:deblock=-1,-1' -c:a aac -b:a 192k -af 'volume=-2dB' "$dest"
