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
    command -v "$t" >/dev/null 2>&1 || echo "WARN: $t not found (install: build-essential cmake zstd cups-ppdc)"
done
echo "NOTE: ppdc comes from 'cups-ppdc' (Debian/Ubuntu). CMake from SDK host tools also works."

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

# WORKAROUND: ImmortalWrt 25.12.2's net/nginx feed defines nginx-mod-* packages
# with self-referential DEPENDS (e.g. "PACKAGE_nginx-mod-njs depends on
# PACKAGE_nginx-mod-njs"), which makes Kconfig abort with "recursive dependency
# detected!" while generating tmp/.config-package.in during make defconfig /
# oldconfig. We don't need nginx at all for brlaser, so remove the offending
# feed symlink(s) before running defconfig. This leaves libcups and all other
# packages intact.
echo "--- Remove nginx feed symlinks (Kconfig recursive-dependency workaround) ---"
find package/feeds -maxdepth 2 -type l \( -name 'nginx*' -o -lname '*/net/nginx' \) -print -delete || true

make defconfig

echo "=== 5. Prebuild CUPS deps so staging headers/libs are ready ==="
# Build libcups (provides cups/raster.h + libcupsimage.so in staging_dir) and
# its own dependencies first. -j1 V=s keeps the log readable on failure.
make -j1 V=s package/libcups/compile
make -j1 V=s package/libcupsimage/compile

echo "=== 6. Compile brlaser ==="
make -j1 V=s package/brlaser/compile

echo "=== 7. Locate output apk ==="
find bin -name 'brlaser*.apk' -print
echo "=== DONE ==="
