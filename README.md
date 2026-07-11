# DroidCast (openskill-droidcast)

안드로이드 화면을 맥에서 미러링하는 **scrcpy 런처 앱**. 유선/무선 원클릭, 무선 자동 재연결, 최초 1회 페어링 폼 내장. adb·scrcpy가 앱에 들어있어 **추가 설치가 필요 없습니다.**

> 만든이: **최주호** · getinthere@naver.com · **openskill**

## ⚠️ 안드로이드 전용
scrcpy/adb 기반이라 **안드로이드만** 됩니다. **아이폰(iOS)은 지원하지 않습니다.**

## 설치 (친구용)
1. [Releases](../../releases)에서 `DroidCast-x.y.z.dmg` 다운로드
2. dmg 열고 `DroidCast.app`을 `Applications`로 드래그
3. **최초 1회**: 앱을 **우클릭 → 열기** → 경고창에서 다시 **열기**
   (서명 없는 무료 배포라 Gatekeeper가 막습니다. 한 번만 하면 됩니다)
   - 안 열리면 터미널에서: `xattr -dr com.apple.quarantine /Applications/DroidCast.app`
4. brew·adb·scrcpy 설치 **불필요** (앱에 내장됨)

## 사용
앱 실행 → 메뉴에서 선택:
- **🔌 유선 연결** — USB로 바로 미러링
- **📶 무선 자동 연결** — 이미 페어링한 기기 자동 연결 (mDNS로 IP 자동 탐색)
- **➕ 새 기기 페어링** — 다른 기기 최초 연결 (아래 참고)
- **⛔️ 연결 해제** — 무선 연결 해제 + 미러링 종료

**무선 최초 연결(페어링):** 폰에서 `설정 > 개발자 옵션 > 무선 디버깅 > "페어링 코드로 기기 페어링"` 을 열고, 뜨는 **IP · 포트 · 6자리 코드**를 앱 폼에 입력하면 됩니다. 한 번 페어링하면 이후엔 자동 연결됩니다(무선 디버깅이 켜져 있는 한).

## 빌드 (개발자용)
```bash
brew install dylibbundler librsvg scrcpy android-platform-tools
build/build-app.sh      # dist/DroidCast.app 생성 (자체포함)
build/make-dmg.sh       # dist/DroidCast-x.y.z.dmg 생성
```

## 구성
- `src/droidcast-launcher` — 메뉴·자동연결·페어링 오케스트레이션 (bash)
- `src/pair-dialog.swift` — IP·포트·코드 3칸 페어링 폼 (Swift/AppKit)
- `build/build-app.sh` — adb·scrcpy·dylib 임베드 + ad-hoc 서명
- `build/make-dmg.sh` — dmg 패키징

## 라이선스
- 우리 코드: **MIT** ([LICENSE](LICENSE))
- 번들 구성요소: scrcpy·adb(Apache-2.0), FFmpeg(GPL/LGPL), SDL3(zlib), libusb(LGPL) — [THIRD_PARTY_LICENSES/](THIRD_PARTY_LICENSES) 참고
- FFmpeg가 GPL이므로 본 배포물은 **소스 공개 상태(이 저장소)**로 제공됩니다. 상업적 판매보다 오픈소스 공유를 권장합니다.
