#!/bin/bash
# Builds the .pkg installers of DavinciSafeZones, ShotcutSafeZones and PremiereSafeZones on a Mac with Xcode's tools.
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
  productbuild --distribution "dist/mac/$name.xml" --package-path dist/mac "dist/$name.pkg"
}

resolve=dist/mac/resolve
mkdir -p "$resolve/Workflow Integration Plugins" "$resolve/DavinciSafeZones"
cp DavinciSafeZones.lua "$resolve/Workflow Integration Plugins"
cp overlays/*.png "$resolve/DavinciSafeZones"
cp mac/DavinciSafeZones.xml dist/mac
package DavinciSafeZones "$resolve" "/Library/Application Support/Blackmagic Design/DaVinci Resolve"

for cpu in arm64 x86_64; do
  xcrun swiftc -O -swift-version 5 -target "$cpu-apple-macos12" mac/SafeZones.swift -o "dist/mac/$cpu"
done
for name in ShotcutSafeZones PremiereSafeZones; do
  root=dist/mac/$name
  app="$root/$name.app/Contents"
  mkdir -p "$app/MacOS" "$app/Resources" "$root-scripts"
  lipo -create dist/mac/arm64 dist/mac/x86_64 -output "$app/MacOS/$name"
  cp overlays/*.png "$app/Resources"
  sed "s/VERSION/$version/; s/TOOL/$name/g" mac/Info.plist > "$app/Info.plist"
  codesign --force --sign - "$root/$name.app" # Apple silicon won't run unsigned code
  # Without this, macOS would update a copy of the app that was moved somewhere else.
  pkgbuild --analyze --root "$root" "$root.plist"
  plutil -replace 0.BundleIsRelocatable -bool NO "$root.plist"
  sed "s/TOOL/$name/g" mac/preinstall > "$root-scripts/preinstall"
  chmod +x "$root-scripts/preinstall"
  sed "s/TOOL/$name/g" mac/app.xml > "dist/mac/$name.xml"
  package $name "$root" /Applications --component-plist "$root.plist" --scripts "$root-scripts"
done

cd dist
for file in *.pkg; do shasum -a 256 "$file" | tee "$file.sha256"; done
