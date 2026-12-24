#!/usr/bin/env bash
set -euo pipefail
# Linux: clang 22, llvm-lipo 11 or newer, cctools ld64 609, ldid and iPhoneOS16.5.sdk.
# Use a compiler that emits the current arm64e ABI (PAC00).
export LC_ALL=C
cd "$(dirname "$0")/.."
: "${SDKROOT:?Set SDKROOT to an iPhoneOS SDK (tested with 16.5)}"
: "${LD64:?Set LD64 to an absolute path to cctools ld64 (tested with 609)}"
for tool in clang llvm-lipo ldid dpkg-deb python3; do command -v "$tool" >/dev/null; done
version=$(python3 Tools/version.py)
python3 - <<'PY_OPTIONS'
from pathlib import Path
import runpy
assert Path("Common/Options.h").read_text()==runpy.run_path("Tools/options.py")["generate"](), "Regenerate Options.h first"
PY_OPTIONS
mkdir -p build packages
D=$(mktemp -d "$PWD/build/ccplus.XXXXXXXX")
P=ControllCenterPlusPrefs
T=ControllCenterPlus
M=MusicPlus
archname=iphoneos-arm64
prefix=/var/jb
installprefix=$prefix
scheme=(-Wl,-rpath,/var/jb/Library/Frameworks -Wl,-rpath,/var/jb/usr/lib)
substrate=(-LTools -lCydiaSubstrate)
prefs_only=0
for flag in "$@"; do
    case "$flag" in
        --roothide)
            archname=iphoneos-arm64e
            prefix=""
            installprefix=@loader_path/.jbroot
            scheme=(-DCCP_ROOTHIDE=1 -LTools/RootHide -lroothide)
            substrate=(-LTools/RootHide -lsubstrate)
            ;;
        --prefs-only) prefs_only=1 ;;
        *) echo "Usage: bash Tools/build.sh [--roothide] [--prefs-only]" >&2; exit 2 ;;
    esac
done
if (( ! prefs_only )); then trap 'rm -rf -- "$D"' EXIT; fi
LIB="$D/stage$prefix/Library"
B="$LIB/PreferenceBundles/$P.bundle"
MS="$LIB/MobileSubstrate/DynamicLibraries"
MB="$LIB/ControlCenter/Bundles/$M.bundle"
mkdir -p "$B" "$MS" "$D/stage/DEBIAN"
cp -R layout/Library/. "$LIB/"
cp -R Prefs/Resources/. "$B/"
mkdir -p "$LIB/Application Support/ControllCenter Plus"
cp "$T.plist" CCPMMixer.plist CCPMRemote.plist "$MS/"
sed "s/^Architecture: iphoneos-arm64$/Architecture: $archname/" control > "$D/stage/DEBIAN/control"
compile() {
    local arch="$1" dst="$2" id="$3"
    shift 3
    local common=(Common/CCPrefs.m)
    if [[ "$dst" != "$T" ]]; then common+=(Common/MusicArt.m Common/CCPMFramePump.m); fi
    if [[ "$dst" == "$M" ]]; then common+=(Common/CCPMTrack.m); fi
    if [[ "$dst" != "$M" ]]; then common+=(Common/ConnectionTile.m Common/ModuleGIF.m); fi
    clang -target "$arch-apple-ios15.0" -isysroot "$SDKROOT" --ld-path="$LD64" -dynamiclib \
        -Os -fobjc-arc -fblocks -fvisibility=hidden -Wall -Wextra -Wno-unused-parameter \
        -Wno-deprecated-declarations -Werror -ICommon -install_name "$id" \
        "${scheme[@]}" \
        -Wl,-rpath,@loader_path/.jbroot/Library/Frameworks -Wl,-rpath,@loader_path/.jbroot/usr/lib \
        "${common[@]}" -framework Foundation -framework CoreFoundation -framework UIKit -framework QuartzCore \
        -framework CoreGraphics -framework AVFoundation -framework CoreMedia -framework CoreVideo -framework ImageIO \
        -lobjc "$@" -o "$D/$dst.$arch"
}
for a in arm64 arm64e; do
    compile "$a" "$P" "$installprefix/Library/PreferenceBundles/$P.bundle/$P" Prefs/*.m \
        -F"$SDKROOT/System/Library/PrivateFrameworks" -framework Preferences -framework PhotosUI -framework AVKit -framework UniformTypeIdentifiers
    if (( ! prefs_only )); then
        compile "$a" "$M" "$installprefix/Library/ControlCenter/Bundles/$M.bundle/$M" MusicPlus/*.m -framework MediaPlayer -framework AVKit
        tweak_id="@rpath/$T.dylib"
        if [[ $archname == iphoneos-arm64e ]]; then
            tweak_id="$installprefix/Library/MobileSubstrate/DynamicLibraries/$T.dylib"
        fi
        for audio in CCPMMixer CCPMRemote; do
            ident="@rpath/$audio.dylib"
            if [[ $archname == iphoneos-arm64e ]]; then
                ident="$installprefix/Library/MobileSubstrate/DynamicLibraries/$audio.dylib"
            fi
            extra=()
            if [[ $audio == CCPMRemote ]]; then extra=(-framework UIKit); fi
            clang -target "$a-apple-ios15.0" -isysroot "$SDKROOT" --ld-path="$LD64" -dynamiclib \
                -Os -fobjc-arc -fblocks -fvisibility=hidden -install_name "$ident" "${scheme[@]}" \
                -Wl,-rpath,@loader_path/.jbroot/Library/Frameworks -Wl,-rpath,@loader_path/.jbroot/usr/lib \
                "Audio/$audio.m" "${substrate[@]}" -framework Foundation -framework CoreFoundation \
                -framework AudioToolbox "${extra[@]}" -lobjc -o "$D/$audio.$a"
        done
        compile "$a" "$T" "$tweak_id" Runtime/*.m Common/SliderReadout.m "${substrate[@]}"
    fi
done
merge() {
    # Reject legacy arm64e objects before signing a package for iOS 15+.
    local subtype
    subtype=$(od -An -tx1 -j8 -N4 "$D/$1.arm64e" | tr -d '[:space:]')
    if [[ "$subtype" != 02000080 ]]; then
        echo "Expected arm64e PAC00. Check the iOS target and Clang/ld64 versions." >&2
        exit 1
    fi
    llvm-lipo -create "$D/$1.arm64" "$D/$1.arm64e" -output "$2"
    ldid -S "$2"
    llvm-lipo -archs "$2"
}
merge "$P" "$B/$P"
if (( prefs_only )); then echo "$B"; exit 0; fi
merge "$T" "$MS/$T.dylib"
for audio in CCPMMixer CCPMRemote; do merge "$audio" "$MS/$audio.dylib"; done
mkdir -p "$MB"
cp -R MusicPlus/Resources/. "$MB/"
merge "$M" "$MB/$M"
find "$D/stage" -type d -exec chmod 755 {} +
find "$D/stage" -type f -exec chmod 644 {} +
chmod 755 "$B/$P" "$MS/"*.dylib "$MB/$M"
file="packages/com.saoqiang.controllcenter_${version}_${archname}.deb"
dpkg-deb -Zxz --root-owner-group -b "$D/stage" "$file"
python3 Tests/verify_package.py "$file"
