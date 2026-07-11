#!/bin/bash
# DroidCast.app → 배포용 .dmg (드래그 설치)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/DroidCast.app"
[ -d "$APP" ] || { echo "먼저 build/build-app.sh 실행"; exit 1; }
VER="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
STAGE="$ROOT/build/tmp/dmg"; DMG="$ROOT/dist/DroidCast-$VER.dmg"
# 스테이징 복사본은 Spotlight가 중복 앱으로 인덱싱하므로 종료 시(성공/실패 무관) 자동 정리
trap 'rm -rf "$STAGE"' EXIT
rm -rf "$STAGE" "$DMG"; mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "DroidCast" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
echo "생성됨: $DMG"
