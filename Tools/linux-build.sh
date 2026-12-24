#!/usr/bin/env bash
# Linux x86_64, Debian 13. Install locally without sudo, outside the package.
set -euo pipefail
case "${1:-}" in
    ""|--rootless-only) ;;
    *) echo "Usage: bash Tools/linux-build.sh [--rootless-only]" >&2; exit 2 ;;
esac
cd "$(dirname "$0")/.."
cache="${CCP_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/controllcenterplus}"
mkdir -p "$cache"
cache=$(cd "$cache" && pwd)
mkdir -p build
session=$(mktemp -d "$PWD/build/ios.XXXXXXXX")
trap 'rm -rf -- "$session"' EXIT
fetch() {
    local file=$1 sha=$2 url=$3
    if ! echo "$sha  $cache/$file" | sha256sum --check --status 2>/dev/null; then
        curl -fsSL --retry 3 "$url" -o "$session/$file"
        echo "$sha  $session/$file" | sha256sum --check
        cp "$session/$file" "$cache/$file"
    fi
    echo "$sha  $cache/$file" | sha256sum --check
}
fetch sdk.tar.xz 5e0fd3f01266cce4ce012d4a99b38eb56578fca40d09edc81cd83dee958202fb https://github.com/theos/sdks/releases/download/master-146e41f/iPhoneOS16.5.sdk.tar.xz
fetch tools.tar.xz a72a7a577e2fbe2838b6b5e9c72034fa7d114af96f0e1d4b016f18730ce4056e https://github.com/L1ghtmann/llvm-project/releases/download/test-210562a/iOSToolchain-x86_64.tar.xz
fetch ldid d7d8c8b06ec913b2778e3e2e0306b5383e83fafe994a3f8acf25f4a525e2a9e9 https://github.com/ProcursusTeam/ldid/releases/download/v2.1.5-procursus8/ldid_linux_x86_64
tar -xJf "$cache/sdk.tar.xz" -C "$session"
tar -xJf "$cache/tools.tar.xz" -C "$session"
install -m755 "$cache/ldid" "$session/ldid"
while read -r sha name; do
    file="${name}_22.1.8-1~deb13u5_amd64.deb"
    fetch "$file" "$sha" "https://deb.debian.org/debian/pool/main/l/llvm-toolchain-22/$file"
    dpkg-deb -x "$cache/$file" "$session/compiler"
done <<'PACKAGES'
6f6b7f4f6974a2754e6ebf7f8e6286e66cdea062da5e7066adc3a8a44a134f15 clang-22
80d285cb01e065ffd5bd077c1194ffe16097a93a18bb3924cdb84ea4ebb998aa libclang-common-22-dev
2113dcb400bbfebbeb4b2effc2238fde16216383218a7de9f5a0c7763030507b libclang-cpp22
2b299d0615054df8cf0bd9f99b51bad1c4595ee4fa6cda61c060176f90950566 libllvm22
PACKAGES
export SDKROOT="$session/iPhoneOS16.5.sdk" LD64="$session/linux/iphone/bin/ld"
export LD_LIBRARY_PATH="$session/compiler/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export PATH="$session/compiler/usr/lib/llvm-22/bin:$session:$session/linux/iphone/bin:$PATH"
clang --version
bash Tools/build.sh
if [[ ${1:-} == --rootless-only ]]; then
    bash Tests/run.sh "packages/com.saoqiang.controllcenter_$(python3 Tools/version.py)_iphoneos-arm64.deb"
else
    bash Tools/build.sh --roothide
    bash Tests/run.sh
fi
