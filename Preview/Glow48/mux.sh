#!/usr/bin/env bash
set -euo pipefail
python3 - <<'PY'
import json
names=['Tổng quan']+json.load(open('../edition/Prefs/Resources/Settings.json'))['GlowStyles'][0]['rows'][0]['values']+['So sánh 5 độ dày']
ticks=[0,5000,12500,20000,27500,35000,42500,50000,57500,67500]
with open('chapters.ffmeta','w') as f:
 print(';FFMETADATA1\ntitle=ControllCenter Plus • 7 kiểu viền sáng\ncomment=1.2.6-48 • Mô phỏng chuyển động của viền sáng',file=f)
 for i,name in enumerate(names):
  print(f'[CHAPTER]\nTIMEBASE=1/1000\nSTART={ticks[i]}\nEND={ticks[i+1]}\ntitle={name}',file=f)
PY
ffmpeg -y -v error -i picture.mp4 -i score.wav -f ffmetadata -i chapters.ffmeta -map 0:v:0 -map 1:a:0 -map_metadata 2 -map_chapters 2 -c:v copy -c:a aac -b:a 192k -ar 48000 -af 'volume=1.5dB' -movflags +faststart -metadata:s:a:0 language=und "$1"
