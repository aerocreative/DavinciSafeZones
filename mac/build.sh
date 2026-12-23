#!/bin/bash
# Builds dist/DavinciSafeZones.pkg and dist/ShotcutSafeZones.pkg on a Mac with Xcode's tools.
# Usage: build.sh [version]
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:-0.0.0}
mkdir -p dist && rm -rf dist/mac

# Wraps a folder in an installer that works on Intel and Apple silicon.
# Usage: package <name> <folder> <where it goes> <extra pkgbuild options>
package() {
  local name=$1 root=$2 place=$3
  shift 3
  pkgbuild --root "$root" --install-location "$place" --identifier "com.aerocreative.$name" --version "$version" "$@" "dist/mac/$name.pkg"
  productbuild --distribution "mac/$name.xml" --package-path dist/mac "dist/$name.pkg"
}

resolve=dist/mac/resolve
mkdir -p "$resolve/Workflow Integration Plugins" "$resolve/DavinciSafeZones"
cp DavinciSafeZones.lua "$resolve/Workflow Integration Plugins"
cp overlays/*.png "$resolve/DavinciSafeZones"
package DavinciSafeZones "$resolve" "/Library/Application Support/Blackmagic Design/DaVinci Resolve"

shotcut=dist/mac/shotcut
app="$shotcut/ShotcutSafeZones.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
for cpu in arm64 x86_64; do
  xcrun swiftc -O -swift-version 5 -target "$cpu-apple-macos12" shotcut/mac/SafeZones.swift -o "dist/mac/$cpu"
done
lipo -create dist/mac/arm64 dist/mac/x86_64 -output "$app/MacOS/ShotcutSafeZones"
cp overlays/*.png "$app/Resources"
sed "s/VERSION/$version/" shotcut/mac/Info.plist > "$app/Info.plist"
codesign --force --sign - "$shotcut/ShotcutSafeZones.app" # Apple silicon won't run unsigned code
# Without this, macOS would update a copy of the app that was moved somewhere else.
pkgbuild --analyze --root "$shotcut" dist/mac/parts.plist
plutil -replace 0.BundleIsRelocatable -bool NO dist/mac/parts.plist
package ShotcutSafeZones "$shotcut" /Applications --component-plist dist/mac/parts.plist --scripts shotcut/mac/scripts

cd dist
for name in DavinciSafeZones ShotcutSafeZones; do shasum -a 256 $name.pkg | tee $name.pkg.sha256; done
