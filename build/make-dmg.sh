#!/bin/bash
# DroidCast.app → 배포용 .dmg (드래그 설치)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/DroidCast.app"
[ -d "$APP" ] || { echo "먼저 build/build-app.sh 실행"; exit 1; }
VER="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
STAGE="$ROOT/build/tmp/dmg"; DMG="$ROOT/dist/DroidCast-$VER.dmg"
rm -rf "$STAGE" "$DMG"; mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "DroidCast" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
echo "생성됨: $DMG"
