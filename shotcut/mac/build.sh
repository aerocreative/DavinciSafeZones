#!/bin/bash
# Builds dist/ShotcutSafeZones.app for Intel and Apple silicon, and dist/ShotcutSafeZones.pkg.
# Usage: build.sh [version]
set -euo pipefail
cd "$(dirname "$0")/../.."
version=${1:-0.0.0}
root=dist/mac-shotcut
app="$root/Applications/ShotcutSafeZones.app/Contents"
rm -rf "$root" && mkdir -p "$app/MacOS" "$app/Resources"
for cpu in arm64 x86_64; do
  xcrun swiftc -O -swift-version 5 -target "$cpu-apple-macos12" shotcut/mac/SafeZones.swift -o "dist/SafeZones-$cpu"
done
lipo -create dist/SafeZones-arm64 dist/SafeZones-x86_64 -output "$app/MacOS/ShotcutSafeZones"
cp overlays/*.png "$app/Resources"
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.aerocreative.ShotcutSafeZones</string>
  <key>CFBundleName</key><string>ShotcutSafeZones</string>
  <key>CFBundleExecutable</key><string>ShotcutSafeZones</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.video</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
plutil -lint "$app/Info.plist"
codesign --force --sign - "$root/Applications/ShotcutSafeZones.app" # Apple silicon won't run unsigned code
