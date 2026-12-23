#!/bin/bash
# Installs and updates the packages. It changes /Applications, so GitHub runs it.
set -euxo pipefail
support="/Library/Application Support/Blackmagic Design/DaVinci Resolve"
plugins="$support/Workflow Integration Plugins"
install() { sudo installer -pkg "$1" -target /; }

if install dist/DavinciSafeZones.pkg; then echo 'It installed without DaVinci Resolve'; exit 1; fi
sudo mkdir -p "/Applications/DaVinci Resolve/DaVinci Resolve.app" "$plugins"
sudo chmod 777 "$support" "$plugins"
install dist/DavinciSafeZones.pkg
echo "old version" | sudo tee "$plugins/DavinciSafeZones.lua"
install dist/DavinciSafeZones.pkg
cmp DavinciSafeZones.lua "$plugins/DavinciSafeZones.lua"
for picture in tiktok reels shorts; do cmp "overlays/$picture.png" "$support/DavinciSafeZones/$picture.png"; done
[ -r "$plugins/DavinciSafeZones.lua" ]
[ "$(stat -f %Lp "$plugins")" = 777 ] # other plugins still install here
[ "$(stat -f %Lp "$support")" = 777 ]

for name in ShotcutSafeZones PremiereSafeZones; do
  install dist/$name.pkg
  app=/Applications/$name.app
  codesign --verify --strict "$app"
  lipo "$app/Contents/MacOS/$name" -verify_arch arm64 x86_64
  echo "old version" | sudo tee "$app/Contents/Resources/tiktok.png"
  install dist/$name.pkg
  codesign --verify --strict "$app"
done
