#!/bin/bash
# DroidCast 자체포함 .app 빌드
# 빌드 머신(brew에 scrcpy·adb·dylibbundler·librsvg 설치됨)에서 실행 → dist/DroidCast.app
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/DroidCast.app"
C="$APP/Contents"

# ── 빌드 도구 확인 ──
for t in swiftc rsvg-convert iconutil dylibbundler codesign; do
  command -v "$t" >/dev/null || { echo "빌드 도구 없음: $t (brew install dylibbundler librsvg)"; exit 1; }
done
SCRCPY_BIN="$(command -v scrcpy)"; ADB_BIN="$(command -v adb)"
[ -n "$SCRCPY_BIN" ] && [ -n "$ADB_BIN" ] || { echo "scrcpy/adb 없음 (brew install scrcpy android-platform-tools)"; exit 1; }
SERVER="$(brew --prefix scrcpy 2>/dev/null)/share/scrcpy/scrcpy-server"
[ -f "$SERVER" ] || SERVER="$(dirname "$SCRCPY_BIN")/../share/scrcpy/scrcpy-server"
[ -f "$SERVER" ] || { echo "scrcpy-server 못 찾음"; exit 1; }

# libs는 bin과 같은 깊이(Resources/)에 둬야 @loader_path/../libs 가 바이너리·라이브러리 양쪽에서 일치
rm -rf "$APP"; mkdir -p "$C/MacOS" "$C/Resources/bin" "$C/Resources/libs"

# ── 런처 ──
cp "$ROOT/src/droidcast-launcher" "$C/MacOS/droidcast-launcher"; chmod +x "$C/MacOS/droidcast-launcher"

# ── 아이콘 (svg → iconset → icns) ──
ICSET="$ROOT/build/tmp/icon.iconset"; rm -rf "$ICSET"; mkdir -p "$ICSET"
for s in 16 32 128 256 512; do
  rsvg-convert -w $s        -h $s        "$ROOT/assets/icon.svg" -o "$ICSET/icon_${s}x${s}.png"
  rsvg-convert -w $((s*2))  -h $((s*2))  "$ROOT/assets/icon.svg" -o "$ICSET/icon_${s}x${s}@2x.png"
done
iconutil -c icns "$ICSET" -o "$C/Resources/icon.icns"

# ── Info.plist ──
cat > "$C/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>DroidCast</string>
  <key>CFBundleDisplayName</key><string>DroidCast</string>
  <key>CFBundleIdentifier</key><string>com.openskill.droidcast</string>
  <key>CFBundleVersion</key><string>1.0.0</string>
  <key>CFBundleShortVersionString</key><string>1.0.0</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleExecutable</key><string>droidcast-launcher</string>
  <key>CFBundleIconFile</key><string>icon.icns</string>
  <key>LSMinimumSystemVersion</key><string>12.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSHumanReadableCopyright</key><string>© 2026 openskill · 만든이 최주호 (getinthere@naver.com)</string>
  <key>DCAuthor</key><string>최주호</string>
  <key>DCAuthorEmail</key><string>getinthere@naver.com</string>
  <key>DCCompany</key><string>openskill</string>
</dict></plist>
EOF

# ── Swift 폼 컴파일 + 바이너리·서버 복사 ──
swiftc -O -o "$C/Resources/pair-dialog" "$ROOT/src/pair-dialog.swift"
cp "$SCRCPY_BIN" "$C/Resources/bin/scrcpy"
cp "$ADB_BIN"    "$C/Resources/bin/adb"
cp "$SERVER"     "$C/Resources/scrcpy-server"
chmod +x "$C/Resources/bin/scrcpy" "$C/Resources/bin/adb"

# ── dylib 임베드 (자체포함화) ──
# scrcpy가 링크한 비시스템 dylib을 Resources/libs로 복사하고 install name 재작성.
# bin과 libs가 같은 깊이(Resources/)이므로 @loader_path/../libs 가 바이너리·라이브러리 양쪽에서 성립.
dylibbundler -of -b -x "$C/Resources/bin/scrcpy" -d "$C/Resources/libs" -p "@loader_path/../libs"
# adb는 시스템 라이브러리만 써서 번들 불필요 (rpath 경고 방지 위해 시도 안 함)

# ── ad-hoc 서명 ──
codesign --force -s - "$C/Resources/bin/scrcpy"
codesign --force -s - "$C/Resources/bin/adb"
codesign --force -s - "$C/Resources/pair-dialog"
find "$C/Resources/libs" -name '*.dylib' -exec codesign --force -s - {} \; 2>/dev/null || true
codesign --force --deep -s - "$APP"

echo "빌드 완료: $APP"
