#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
temporary=$(mktemp -d)
trap 'rm -rf -- "$temporary"' EXIT
# These are native tests. Keep the iOS assembler and linker out of the host
# compiler's search path, even when the cross toolchain is first in PATH.
host_path="$(getconf PATH):$PATH"
for f in cadence119 flight119 loop119 music119 gif119 theme119 release118 release117 release116 release114 release113 release112 release111 release110 release106 release105 release104 release103 release102 release101 release100 release99 release98 release97 release96 release95 release94 display93 gif_playback82 modulegif81 cadenceSweep80 surface80 visible80 timing80 sparks79 load79 health78 coverage77 capture76 continuity75 background73 info72 corner71 fallback70 continuity69 motion67 spectrum66 bars65 album64 album63 music_layout music_misc music_expanded music_playback entry58 motion57 square53 fit50 gate49 edge48 patterns46 glow45 recording39 cadence39 dismiss38 slider_theme36 tint34 video_isolation release30 preview29 video_targets video_policy video_swipe video_cadence video_fit video_sharing video_controls video_motion video_route stack stack_motion stack_surface stack_interleave stack_sync stack_replay stack_timing layout interaction connections split_geometry stock_size visibility motion playback handoff recording; do
    PATH="$host_path" "${CC_FOR_BUILD:-cc}" -std=c11 -Wall -Wextra -Werror -O2 "Tests/$f.c" -pthread -lm -o "$temporary/$f"
    "$temporary/$f"
done
bash Tests/stress.sh 100000 1
python3 -B Tests/connection54.py 100000 1
python3 -B Tests/paired55.py 100000 1
python3 -B Tests/cell56.py 100000 1
bash Tests/stack_stress.sh 100000 1
python3 Tests/settings.py
python3 -B Tests/exit116.py
python3 -B Tests/connection118.py
python3 -B Tests/corner71.py
PATH="$host_path" python3 -B Tests/opening96.py
PATH="$host_path" python3 -B Tests/info72.py
python3 -B Tests/album63.py
python3 -B Tests/spectrum66.py
PATH="$host_path" python3 -B Tests/status77.py
if [[ $(uname -s) == Linux ]]; then PATH="$host_path" python3 -B Tests/spectrum_meter66.py; fi
PATH="$host_path" python3 -B Tests/album_recheck.py
PATH="$host_path" python3 -B Tests/AlbumRoute.py
PATH="$host_path" python3 -B Tests/replay70.py
if [[ $(uname -s) == Linux ]]; then bash Tests/album_ipc64.sh; fi
# Check the media paths from the same release entry point as the core.
# Host-only can be used on small development hosts without FFmpeg.
export PYTHONDONTWRITEBYTECODE=1
if [[ -n "${PYTHONOPTIMIZE:-}" ]]; then echo 'Tests require Python assertions' >&2; exit 1; fi
for t in language84 video92 integration114; do PATH="$host_path" python3 -B "Tests/$t.py"; done
if command -v ffmpeg >/dev/null && command -v ffprobe >/dev/null; then
    for t in split113 replay31; do PATH="$host_path" python3 -B "Tests/$t.py"; done
elif [[ "${1:-}" == --host-only ]]; then
    echo 'SKIP split113.py and replay31.py (install FFmpeg with libx264 and ffprobe)' >&2
else
    echo 'Release checks require FFmpeg with libx264 and ffprobe' >&2; exit 1
fi
if [[ "${1:-}" == --host-only ]]; then exit 0; fi
version=$(python3 Tools/version.py)
deb="packages/com.saoqiang.controllcenter_${version}_iphoneos-arm64.deb"
if [[ -n "${1:-}" ]]; then deb="$1"; fi
python3 Tests/verify_package.py "$deb"
python3 Tests/verify_overlay.py "$deb"
rh="packages/com.saoqiang.controllcenter_${version}_iphoneos-arm64e.deb"
if [[ $# == 0 && -f "$rh" ]]; then
    python3 Tests/verify_package.py "$rh"
    python3 Tests/verify_overlay.py "$rh"
fi

