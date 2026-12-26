#!/bin/sh
# Builds build/ha_hud.app. Pass --install to copy it to /Applications and open it.
set -eu
cd "$(dirname "$0")/.."

swift build -c release
app=build/ha_hud.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
cp "$(swift build -c release --show-bin-path)/HAHud" "$app/Contents/MacOS/"
cp Resources/Info.plist "$app/Contents/"
codesign --force --sign - "$app"
echo "Built $app"

if [ "${1:-}" = "--install" ]; then
    pkill -x HAHud || true
    rm -rf /Applications/ha_hud.app
    cp -R "$app" /Applications/
    # Leave one copy behind, or Spotlight and Launchpad list the app twice.
    lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
    "$lsregister" -u "$PWD/$app" || true
    rm -rf "$app"
    open /Applications/ha_hud.app
    echo "Installed and opened /Applications/ha_hud.app"
fi
