#!/bin/sh
# One-click cross-compile brlaser (.apk) for ImmortalWrt 25.12.2 ramips/mt7621
# Run on a Linux x86_64 host (Ubuntu/Debian, WSL2, Docker, or GitHub Actions).
# Usage: sh build-brlaser.sh [WORKDIR]
set -e

WORKDIR="${1:-$HOME/brlaser-build}"
SDK="immortalwrt-sdk-25.12.2-ramips-mt7621_gcc-14.3.0_musl.Linux-x86_64.tar.zst"
SDK_URL="https://downloads.immortalwrt.org/releases/25.12.2/targets/ramips/mt7621/${SDK}"
PKG_DIR="$(cd "$(dirname "$0")" && pwd)/brlaser"

echo "=== 0. Check build tools ==="
for t in curl tar make cmake g++ zstd ppdc; do
    command -v "$t" >/dev/null 2>&1 || echo "WARN: $t not found (install: build-essential cmake zstd cups-client)"
done
echo "NOTE: ppdc comes from 'cups-client' (Debian/Ubuntu). CMake from SDK host tools also works."

mkdir -p "$WORKDIR"
cd "$WORKDIR"

echo "=== 1. Download SDK ==="
if [ ! -f "$SDK" ]; then
    curl -fL --retry 3 -o "$SDK" "$SDK_URL"
fi
ls -lh "$SDK"

echo "=== 2. Extract SDK ==="
SDK_DIR="${SDK%.tar.zst}"
if [ ! -d "$SDK_DIR" ]; then
    tar --zstd -xf "$SDK"
fi
cd "$SDK_DIR"

echo "=== 3. Install brlaser package into SDK feed ==="
mkdir -p package/brlaser
cp -r "$PKG_DIR"/. package/brlaser/
chmod +x package/brlaser/files/cups-config-stub package/brlaser/files/brlaser-set-cups-filter-permission

echo "=== 4. Prepare SDK (feeds + defconfig) ==="
./scripts/feeds update -a
./scripts/feeds install -a
make defconfig

echo "=== 5. Prebuild CUPS deps so staging headers/libs are ready ==="
make -j$(nproc) package/libcups/compile package/libcupsimage/compile

echo "=== 6. Compile brlaser ==="
make -j$(nproc) package/brlaser/compile V=s

echo "=== 7. Locate output apk ==="
find bin -name 'brlaser*.apk' -print
echo "=== DONE ==="
