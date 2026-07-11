# openskill-droidcast — 패키징 & GitHub 배포 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 현재 `/Applications/scrcpy.app` 런처를 소스 저장소로 정리하고, adb·scrcpy·의존 라이브러리를 .app 안에 완전 자체포함시켜 brew 없이 돌아가는 `.dmg`를 만들어 GitHub에 오픈소스로 공개한다. 부수적으로 "연결 해제" 버튼을 추가한다.

**Architecture:** bash 런처(오케스트레이션) + Swift 페어링 폼(GUI) + 빌드 스크립트(자체포함 .app 조립) + dmg 패키징. 바이너리는 `dylibbundler`로 dylib을 `Contents/libs`에 임베드하고 런처는 자기 번들 내부 바이너리를 우선 사용한다. 서명은 ad-hoc(무료), 배포는 GitHub Releases + 우클릭>열기 안내.

**Tech Stack:** bash, Swift/AppKit, Homebrew(빌드 머신 전용: dylibbundler·librsvg), `iconutil`, `hdiutil`, `codesign`, `git`/`gh`.

## Global Constraints

- 앱/저장소 이름: **openskill-droidcast** (repo), 표시 이름: **DroidCast** (Info.plist `CFBundleDisplayName`).
- 대상 플랫폼: **macOS 12+ (Apple Silicon arm64)**. Intel은 범위 밖(빌드 머신이 arm64).
- 지원 기기: **안드로이드 전용** (scrcpy/adb 기반). iOS 미지원 — README에 명시.
- 서명: **ad-hoc(`codesign -s -`)**, 공증 없음. 친구는 최초 1회 우클릭>열기.
- 번들: **완전 자체포함** — 친구 맥에 brew/adb/scrcpy 불필요.
- 라이선스: 우리 코드는 **MIT**. 번들되는 scrcpy·adb(Apache-2.0), FFmpeg(GPL/LGPL), SDL2(zlib), libusb(LGPL) 전문·NOTICE를 `THIRD_PARTY_LICENSES/`에 동봉. GPL 의무상 **소스 공개 저장소 링크를 README에 명시**.
- 소스 원본은 현재 동작본: `/Applications/scrcpy.app/Contents/MacOS/scrcpy-launcher`, `/Applications/scrcpy.app/Contents/Resources/pair-dialog.swift`, 아이콘 SVG(`scratchpad/scrcpy_icon.svg`).

---

## File Structure

```
openskill-droidcast/
├── README.md                     # 소개, 설치(우클릭>열기), 안드로이드 전용 고지, 빌드법
├── LICENSE                       # MIT (우리 코드)
├── THIRD_PARTY_LICENSES/         # scrcpy/adb/ffmpeg/SDL2/libusb 라이선스 + NOTICE
├── src/
│   ├── droidcast-launcher        # bash 런처 (bundle-relative, 연결해제 버튼 포함)
│   └── pair-dialog.swift         # Swift 3칸 페어링 폼
├── assets/
│   └── icon.svg                  # 미러링 아이콘 소스
├── build/
│   ├── build-app.sh              # 자체포함 .app 조립 (compile+icns+binaries+dylibbundler+adhoc sign)
│   └── make-dmg.sh               # .app → .dmg
└── docs/superpowers/plans/2026-07-11-package-and-publish.md
```

각 파일 책임:
- `src/droidcast-launcher`: 메뉴(유선/무선/새기기/**연결해제**) + 자동연결 폴링 + 페어링. 번들 내부 `bin/` 우선.
- `build/build-app.sh`: 빌드 머신(brew 설치됨)에서 실행 → 배포용 `dist/DroidCast.app` 생성.
- `build/make-dmg.sh`: `dist/DroidCast.app` → `dist/DroidCast-<ver>.dmg`.

---

## Task 1: 저장소 초기화 + 현재 소스 반입

**Files:**
- Create: `/Users/getinthere/openskill-droidcast/.gitignore`
- Create: `/Users/getinthere/openskill-droidcast/src/droidcast-launcher` (현재 런처 복사)
- Create: `/Users/getinthere/openskill-droidcast/src/pair-dialog.swift` (현재 폼 복사)
- Create: `/Users/getinthere/openskill-droidcast/assets/icon.svg` (아이콘 SVG 복사)
- Create: `/Users/getinthere/openskill-droidcast/LICENSE` (MIT)

**Interfaces:**
- Produces: repo 스캐폴드와 `src/`의 동작하는 런처·폼 소스. 이후 태스크가 이 파일들을 수정/빌드.

- [ ] **Step 1: git 저장소 초기화**

```bash
cd /Users/getinthere/openskill-droidcast
git init
printf 'dist/\n*.dmg\n.DS_Store\nbuild/tmp/\n' > .gitignore
```

- [ ] **Step 2: 현재 동작 소스 반입**

```bash
cd /Users/getinthere/openskill-droidcast
cp "/Applications/scrcpy.app/Contents/MacOS/scrcpy-launcher" src/droidcast-launcher
cp "/Applications/scrcpy.app/Contents/Resources/pair-dialog.swift" src/pair-dialog.swift
cp "/private/tmp/claude-501/-Users-getinthere/"*"/scratchpad/scrcpy_icon.svg" assets/icon.svg 2>/dev/null \
  || cp ~/openskill-droidcast/assets/icon.svg assets/icon.svg  # 이미 있으면 유지
chmod +x src/droidcast-launcher
```

- [ ] **Step 3: LICENSE(MIT) 작성**

```bash
cat > LICENSE <<'EOF'
MIT License

Copyright (c) 2026 openskill-droidcast

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
EOF
```

- [ ] **Step 4: 반입 검증**

Run: `cd /Users/getinthere/openskill-droidcast && ls src assets LICENSE && bash -n src/droidcast-launcher && echo OK`
Expected: 파일 존재 + `OK` (런처 문법 통과)

- [ ] **Step 5: 커밋**

```bash
cd /Users/getinthere/openskill-droidcast
git add -A && git commit -m "chore: init repo with working launcher/form/icon sources"
```

---

## Task 2: "연결 해제" 버튼 추가 (기능)

메뉴 버튼이 4개(유선/무선/새기기/연결해제)가 되어 osascript `display dialog`의 **버튼 3개 제한**을 넘는다. 메뉴를 `choose from list`(취소 포함, 항목 무제한)로 교체한다.

**Files:**
- Modify: `src/droidcast-launcher` (메뉴 + `run_disconnect()` 추가)

**Interfaces:**
- Consumes: 기존 헬퍼 `list_devices`, `notify`, `dialog`, `$ADB`.
- Produces: `run_disconnect()` (무선 adb 연결 해제 + 실행중 scrcpy 종료), `--disconnect` 인자 훅.

- [ ] **Step 1: `run_disconnect()` 함수 추가** (`run_new_pair()` 아래에 삽입)

```bash
# ── 기존 기기 연결 해제 ─────────────────────────────────
run_disconnect() {
  local wl
  wl="$(list_devices | grep -E ':[0-9]+$|_adb-tls|_tcp' | tr '\n' ' ')"
  pkill -x scrcpy 2>/dev/null          # 미러링 창 닫기
  "$ADB" disconnect >/dev/null 2>&1    # 무선 adb 연결 전부 해제
  dbg "run_disconnect: 해제한 무선기기=[$wl]"
  if [ -n "$wl" ]; then
    dialog "무선 연결을 해제했습니다.\n\n해제된 기기: $wl"
  else
    dialog "해제할 무선 연결이 없습니다."
  fi
}
```

- [ ] **Step 2: 인자 훅에 `--disconnect` 추가** (기존 `case "$1"` 블록)

```bash
case "$1" in
  --wired)      shift; run_usb "$@" ;;
  --wireless)   shift; run_wifi "$@" ;;
  --newpair)    shift; run_new_pair "$@" ;;
  --disconnect) shift; run_disconnect "$@" ;;
esac
```

- [ ] **Step 3: 메인 메뉴를 `choose from list`로 교체** (기존 `display dialog` 3버튼 메뉴 블록 전체를 대체)

```bash
CH="$(osascript -e 'set opts to {"🔌 유선 연결", "📶 무선 자동 연결", "➕ 새 기기 페어링", "⛔️ 연결 해제"}' \
  -e 'set r to choose from list opts with title "DroidCast" with prompt "연결 방식을 선택하세요" default items {"📶 무선 자동 연결"} OK button name "선택" cancel button name "취소"' \
  -e 'if r is false then return "" else return item 1 of r' 2>/dev/null)"
case "$CH" in
  *유선*)   run_usb "$@" ;;
  *무선*)   run_wifi "$@" ;;
  *새*)     run_new_pair "$@" ;;
  *해제*)   run_disconnect "$@" ;;
  *)        exit 0 ;;   # 취소
esac
```

- [ ] **Step 4: 문법 + 동작 검증**

Run: `bash -n src/droidcast-launcher && cp src/droidcast-launcher /Applications/scrcpy.app/Contents/MacOS/scrcpy-launcher && /Applications/scrcpy.app/Contents/MacOS/scrcpy-launcher --disconnect; echo "exit=$?"`
Expected: 문법 통과. 실행 시 무선 연결 해제 dialog가 뜨고 `adb devices`에서 무선 기기 사라짐. `exit=0`.

- [ ] **Step 5: 커밋**

```bash
cd /Users/getinthere/openskill-droidcast
git add src/droidcast-launcher && git commit -m "feat: add disconnect action + choose-from-list menu"
```

---

## Task 3: 런처를 번들 상대경로로 전환 (자체포함 대비)

현재 런처는 `/opt/homebrew/bin`을 하드코딩한다. 번들 내부 `Contents/Resources/bin`의 adb·scrcpy를 우선 사용하고, `SCRCPY_SERVER_PATH`를 번들 서버로 지정하도록 헤더를 바꾼다. (brew는 개발 머신 폴백으로만 남김)

**Files:**
- Modify: `src/droidcast-launcher` (최상단 PATH/환경 블록)

**Interfaces:**
- Produces: 번들 내부 바이너리 우선 실행 로직. Task 4 빌드가 `Resources/bin/{adb,scrcpy}`, `Resources/scrcpy-server`, `Resources/pair-dialog`를 채운다.

- [ ] **Step 1: 헤더 교체** (기존 `export PATH=...` 및 `SCRCPY/ADB/HERE/PAIRDLG` 정의 블록)

```bash
#!/bin/bash
# DroidCast 런처 — 유선/무선/새기기/연결해제
SELF="$(cd "$(dirname "$0")" && pwd)"          # .../Contents/MacOS
RES="$(cd "$SELF/../Resources" && pwd)"        # .../Contents/Resources
BIN="$RES/bin"                                  # 번들 바이너리
# 번들 내부 우선, 없으면 brew(개발머신) 폴백
export PATH="$BIN:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
# 번들 서버가 있을 때만 지정(없는데 지정하면 scrcpy가 실패 → 개발머신 brew 폴백 보호)
[ -f "$RES/scrcpy-server" ] && export SCRCPY_SERVER_PATH="$RES/scrcpy-server"
SCRCPY="$(command -v scrcpy)"
ADB="$(command -v adb)"
export ADB                                       # scrcpy가 쓰는 adb 고정
PAIRDLG="$RES/pair-dialog"
```

- [ ] **Step 2: 개발 머신에서 회귀 검증** (아직 brew 폴백으로 동작해야 함)

Run: `bash -n src/droidcast-launcher && cp src/droidcast-launcher /Applications/scrcpy.app/Contents/MacOS/scrcpy-launcher && /Applications/scrcpy.app/Contents/MacOS/scrcpy-launcher --wireless & sleep 8; pgrep -x scrcpy && echo RUNNING; pkill -x scrcpy`
Expected: `RUNNING` (brew 폴백으로 여전히 무선 자동연결·미러링). `SCRCPY_SERVER_PATH`는 아직 번들에 서버가 없어도 brew scrcpy가 자기 기본 서버를 씀 → 정상.

- [ ] **Step 3: 커밋**

```bash
cd /Users/getinthere/openskill-droidcast
git add src/droidcast-launcher && git commit -m "refactor: use bundle-relative binaries with brew fallback"
```

---

## Task 4: `build-app.sh` — 자체포함 .app 조립

빌드 머신(brew에 scrcpy·adb·dylibbundler·librsvg 설치됨)에서 실행하면 `dist/DroidCast.app`을 생성한다. adb·scrcpy·scrcpy-server·모든 dylib을 임베드하고 ad-hoc 서명한다.

**Files:**
- Create: `build/build-app.sh`

**Interfaces:**
- Consumes: `src/droidcast-launcher`, `src/pair-dialog.swift`, `assets/icon.svg`.
- Produces: `dist/DroidCast.app` (brew 없이 실행 가능, ad-hoc 서명됨).

- [ ] **Step 1: 빌드 의존성 확인 스크립트 헤더 작성**

```bash
#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/DroidCast.app"
C="$APP/Contents"
for t in swiftc rsvg-convert iconutil dylibbundler codesign; do
  command -v "$t" >/dev/null || { echo "빌드 도구 없음: $t (brew install dylibbundler librsvg)"; exit 1; }
done
SCRCPY_BIN="$(command -v scrcpy)"; ADB_BIN="$(command -v adb)"
SERVER="$(brew --prefix scrcpy 2>/dev/null)/share/scrcpy/scrcpy-server"
[ -f "$SERVER" ] || SERVER="$(dirname "$SCRCPY_BIN")/../share/scrcpy/scrcpy-server"
[ -f "$SERVER" ] || { echo "scrcpy-server 못 찾음"; exit 1; }
rm -rf "$APP"; mkdir -p "$C/MacOS" "$C/Resources/bin" "$C/libs"
```

- [ ] **Step 2: 번들 뼈대(Info.plist) + 런처 + 아이콘 생성**

```bash
cp "$ROOT/src/droidcast-launcher" "$C/MacOS/droidcast-launcher"; chmod +x "$C/MacOS/droidcast-launcher"
# 아이콘: svg → iconset → icns
ICSET="$ROOT/build/tmp/icon.iconset"; rm -rf "$ICSET"; mkdir -p "$ICSET"
for s in 16 32 128 256 512; do
  rsvg-convert -w $s -h $s "$ROOT/assets/icon.svg" -o "$ICSET/icon_${s}x${s}.png"
  rsvg-convert -w $((s*2)) -h $((s*2)) "$ROOT/assets/icon.svg" -o "$ICSET/icon_${s}x${s}@2x.png"
done
iconutil -c icns "$ICSET" -o "$C/Resources/icon.icns"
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
```

- [ ] **Step 3: Swift 폼 컴파일 + 바이너리·서버 복사**

```bash
swiftc -O -o "$C/Resources/pair-dialog" "$ROOT/src/pair-dialog.swift"
cp "$SCRCPY_BIN" "$C/Resources/bin/scrcpy"
cp "$ADB_BIN"    "$C/Resources/bin/adb"
cp "$SERVER"     "$C/Resources/scrcpy-server"
chmod +x "$C/Resources/bin/scrcpy" "$C/Resources/bin/adb"
```

- [ ] **Step 4: dylib 임베드 (dylibbundler로 자체포함화)**

```bash
# scrcpy가 링크한 모든 비시스템 dylib을 Contents/libs로 복사하고 install name 재작성
dylibbundler -of -b -x "$C/Resources/bin/scrcpy" -d "$C/libs" -p "@loader_path/../../libs"
# adb도 동일 처리 (대개 시스템 libc++만 쓰지만 안전하게)
dylibbundler -of -b -x "$C/Resources/bin/adb" -d "$C/libs" -p "@loader_path/../../libs" || true
```

- [ ] **Step 5: ad-hoc 서명**

```bash
codesign --force --deep -s - "$C/Resources/pair-dialog"
codesign --force --deep -s - "$C/Resources/bin/scrcpy"
codesign --force --deep -s - "$C/Resources/bin/adb"
codesign --force --deep -s - "$APP"
echo "빌드 완료: $APP"
```

- [ ] **Step 6: 자체포함 검증 (핵심 — brew 경로 차단 후 실행)**

Run:
```bash
chmod +x build/build-app.sh && build/build-app.sh
# brew를 PATH에서 뺀 상태로 번들 앱 실행 → 자체 바이너리만으로 도는지
env PATH="/usr/bin:/bin" dist/DroidCast.app/Contents/MacOS/droidcast-launcher --wireless & \
  sleep 10; pgrep -x scrcpy && echo SELF_CONTAINED_OK; pkill -x scrcpy
otool -L dist/DroidCast.app/Contents/Resources/bin/scrcpy | grep -q '@loader_path' && echo DYLIB_EMBEDDED_OK
```
Expected: `SELF_CONTAINED_OK` (brew 없이 미러링됨) + `DYLIB_EMBEDDED_OK` (dylib이 번들 내부 참조). 기기 연결/무선디버깅 필요.

- [ ] **Step 7: 커밋**

```bash
cd /Users/getinthere/openskill-droidcast
git add build/build-app.sh && git commit -m "feat: self-contained .app build script (dylibbundler + adhoc sign)"
```

---

## Task 5: `make-dmg.sh` — .dmg 패키징

**Files:**
- Create: `build/make-dmg.sh`

**Interfaces:**
- Consumes: `dist/DroidCast.app`.
- Produces: `dist/DroidCast-<version>.dmg` (Applications 심볼릭 링크 포함, 드래그 설치).

- [ ] **Step 1: dmg 스크립트 작성**

```bash
#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/DroidCast.app"
VER="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$APP/Contents/Info.plist")"
STAGE="$ROOT/build/tmp/dmg"; DMG="$ROOT/dist/DroidCast-$VER.dmg"
[ -d "$APP" ] || { echo "먼저 build-app.sh 실행"; exit 1; }
rm -rf "$STAGE" "$DMG"; mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname "DroidCast" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
echo "생성됨: $DMG"
```

- [ ] **Step 2: 패키징 + 검증**

Run: `chmod +x build/make-dmg.sh && build/make-dmg.sh && hdiutil attach dist/DroidCast-1.0.0.dmg -readonly && ls "/Volumes/DroidCast" && hdiutil detach "/Volumes/DroidCast"`
Expected: `DroidCast.app`과 `Applications` 링크가 보임.

- [ ] **Step 3: 커밋**

```bash
cd /Users/getinthere/openskill-droidcast
git add build/make-dmg.sh && git commit -m "feat: dmg packaging script"
```

---

## Task 6: README·라이선스 고지 + GitHub 공개/릴리스

**Files:**
- Create: `README.md`
- Create: `THIRD_PARTY_LICENSES/scrcpy-LICENSE`, `.../platform-tools-NOTICE`, `.../ffmpeg-COPYING`, `.../SDL2-LICENSE`, `.../libusb-COPYING`

**Interfaces:**
- Consumes: 완성된 스크립트·소스.
- Produces: 공개 저장소 + 첫 릴리스(dmg 첨부).

- [ ] **Step 1: 서드파티 라이선스 수집**

```bash
cd /Users/getinthere/openskill-droidcast && mkdir -p THIRD_PARTY_LICENSES
cp "$(brew --prefix scrcpy)/../.brew/scrcpy.rb" THIRD_PARTY_LICENSES/ 2>/dev/null || true
curl -sL https://raw.githubusercontent.com/Genymobile/scrcpy/master/LICENSE -o THIRD_PARTY_LICENSES/scrcpy-LICENSE
curl -sL https://www.apache.org/licenses/LICENSE-2.0.txt -o THIRD_PARTY_LICENSES/Apache-2.0.txt
curl -sL https://raw.githubusercontent.com/FFmpeg/FFmpeg/master/COPYING.GPLv2 -o THIRD_PARTY_LICENSES/ffmpeg-COPYING.GPLv2
curl -sL https://raw.githubusercontent.com/libsdl-org/SDL/main/LICENSE.txt -o THIRD_PARTY_LICENSES/SDL2-LICENSE
curl -sL https://raw.githubusercontent.com/libusb/libusb/master/COPYING -o THIRD_PARTY_LICENSES/libusb-COPYING
```

- [ ] **Step 2: README 작성** (핵심 항목 포함)

```bash
cat > README.md <<'EOF'
# DroidCast (openskill-droidcast)

안드로이드 화면을 맥에서 미러링하는 scrcpy 런처 앱. 유선/무선 원클릭, 무선 자동 재연결, 최초 1회 페어링 폼 내장.

## ⚠️ 안드로이드 전용
scrcpy/adb 기반이라 **안드로이드만** 됩니다. **아이폰(iOS)은 지원하지 않습니다.**

## 설치 (친구용)
1. Releases에서 `DroidCast-x.y.z.dmg` 다운로드
2. dmg 열고 `DroidCast.app`을 `Applications`로 드래그
3. **최초 1회**: 앱을 **우클릭 → 열기** (서명 없는 앱이라 Gatekeeper 경고 → "열기") 
   또는 `xattr -dr com.apple.quarantine /Applications/DroidCast.app`
4. brew·adb·scrcpy 설치 불필요 (앱에 내장됨)

## 사용
앱 실행 → 유선 / 무선 자동 / 새 기기 페어링 / 연결 해제 중 선택.
무선 최초 연결: 폰 개발자옵션 > 무선 디버깅 > "페어링 코드로 기기 페어링" 값 입력.

## 빌드 (개발자용)
```
brew install dylibbundler librsvg scrcpy android-platform-tools
build/build-app.sh      # dist/DroidCast.app 생성
build/make-dmg.sh       # dist/DroidCast-x.y.z.dmg 생성
```

## 라이선스
우리 코드: MIT (LICENSE). 번들: scrcpy·adb(Apache-2.0), FFmpeg(GPL/LGPL), SDL2(zlib), libusb(LGPL) — THIRD_PARTY_LICENSES/ 참고. FFmpeg가 GPL이므로 본 배포물은 소스 공개 상태로 제공됩니다(이 저장소).
EOF
```

- [ ] **Step 3: 커밋 + GitHub 공개**

```bash
cd /Users/getinthere/openskill-droidcast
git add -A && git commit -m "docs: README + third-party license notices"
gh repo create openskill-droidcast --public --source=. --remote=origin --push
```

- [ ] **Step 4: 첫 릴리스 + dmg 첨부**

```bash
cd /Users/getinthere/openskill-droidcast
gh release create v1.0.0 dist/DroidCast-1.0.0.dmg \
  --title "DroidCast v1.0.0" \
  --notes "안드로이드 화면 미러링 런처. macOS 12+ (Apple Silicon). 설치: dmg 열고 Applications로 드래그 → 최초 1회 우클릭>열기."
```

- [ ] **Step 5: 배포본 최종 검증 (친구 시나리오 모사)**

Run:
```bash
URL="$(gh release view v1.0.0 --json assets -q '.assets[0].url' 2>/dev/null)"
echo "release asset: $URL"
# 다운로드 폴더에서 quarantine 붙은 상태로 열기 테스트
cp dist/DroidCast-1.0.0.dmg ~/Downloads/ && xattr -w com.apple.quarantine "0081;0;Safari;" ~/Downloads/DroidCast-1.0.0.dmg
hdiutil attach ~/Downloads/DroidCast-1.0.0.dmg && cp -R "/Volumes/DroidCast/DroidCast.app" /tmp/DC-test.app && hdiutil detach "/Volumes/DroidCast"
codesign -dv /tmp/DC-test.app 2>&1 | grep -q 'adhoc' && echo ADHOC_OK
```
Expected: release asset URL 출력, `ADHOC_OK`. (실제 실행은 우클릭>열기 후 안드로이드 기기로 확인)

---

## Self-Review

- **Spec coverage:** GitHub 공개(Task 6) ✓ / 자체포함 번들(Task 4) ✓ / dmg 더블클릭 설치(Task 5·6) ✓ / 연결 해제 버튼(Task 2) ✓ / 소스 수정→재빌드 흐름(Task 4·5 스크립트) ✓ / 안드로이드 전용·iOS 미지원 고지(Global + README) ✓ / 판매·라이선스(Global + README, FFmpeg GPL 주의) ✓.
- **미해결/리스크:** dylibbundler가 scrcpy의 전 dylib을 100% 잡는지는 Task 4 Step 6 검증에서 확인(누락 시 `otool -L`로 잔여 `/opt/homebrew` 참조 찾아 수동 추가). ad-hoc 서명 앱은 친구가 반드시 우클릭>열기 필요 — README 명시함.
- **네이밍 일관성:** 런처 파일명 `droidcast-launcher`(Info.plist `CFBundleExecutable`와 일치), 함수 `run_usb/run_wifi/run_new_pair/run_disconnect` 일관.
```
