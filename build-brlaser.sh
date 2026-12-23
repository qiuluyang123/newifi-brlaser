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

echo "=== 4. Prepare SDK feeds (TARGETED install, NOT 'install -a') ==="
./scripts/feeds update -a
# IMPORTANT: Do NOT run "./scripts/feeds install -a". That symlinks EVERY feed
# package into package/feeds/, and ImmortalWrt 25.12.2 has several packages with
# broken Kconfig self-referential DEPENDS / select loops (nginx-mod-*, rsyslog,
# qemu, gensio, asterisk, ...). make defconfig/oldconfig then aborts with
# "recursive dependency detected!", and the aborted config step also leaves
# tmp/.packagedeps unbuilt so "make package/libcups/compile" reports
# "No rule to make target".
# Instead, install ONLY libcups: feeds install <name> recursively installs just
# that package's build/runtime dependency closure, none of which are the broken
# packages above. libcups provides cups/raster.h + libcupsimage.so for brlaser.
./scripts/feeds install libcups libcupsimage

echo "=== 5. Select brlaser and resolve all +DEPENDS via make defconfig ==="
# The SDK ships a preconfigured .config. Enabling CONFIG_PACKAGE_brlaser makes
# Kconfig 'select' its +DEPENDS (libcupsimage, libcups, libstdcpp, plus their
# transitive library deps) automatically.
grep -q '^CONFIG_PACKAGE_brlaser=y' .config || echo 'CONFIG_PACKAGE_brlaser=y' >> .config
make defconfig

echo "=== 6. Build brlaser + its dependency closure ==="
make -j$(nproc) || make package/brlaser/compile -j1 V=sc

echo "=== 7. Locate output apk ==="
find bin -name 'brlaser*.apk' -print
echo "=== DONE ==="
