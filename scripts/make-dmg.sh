#!/bin/zsh
# Crée dist/SnapBar-<version>.dmg : compile SnapBar en Release puis l'emballe
# dans une image disque avec un raccourci vers le dossier Applications.
set -euo pipefail
cd "$(dirname "$0")/.."

xcodegen generate -q
xcodebuild -scheme SnapBar -configuration Release -destination 'generic/platform=macOS' -derivedDataPath build/release build | xcbeautify --quiet

APP="build/release/Build/Products/Release/SnapBar.app"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
STAGE="build/dmg"
DMG="dist/SnapBar-$VERSION.dmg"

rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE" dist
ditto "$APP" "$STAGE/SnapBar.app"
ln -s /Applications "$STAGE/Applications"

hdiutil create -volname "SnapBar $VERSION" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov "$DMG" 2>&1 | grep -v deprecated || true
rm -rf "$STAGE"
echo "✅ $DMG"
