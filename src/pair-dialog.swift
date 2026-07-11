import Cocoa

// scrcpy 무선 페어링 입력 폼 — 한 창에 IP / 포트 / 코드 3칸
// 사용법: pair-dialog [기본IP] [기본포트]
// 출력: 연결 시 stdout 에 "IP\t포트\t코드" 한 줄, exit 0 / 취소 시 exit 1

let args = CommandLine.arguments
let defIP   = args.count > 1 ? args[1] : ""
let defPort = args.count > 2 ? args[2] : ""

let app = NSApplication.shared
app.setActivationPolicy(.regular)

final class Delegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var ipField: NSTextField!
    var portField: NSTextField!
    var codeField: NSTextField!

    func makeLabel(_ s: String, frame: NSRect, bold: Bool = false) -> NSTextField {
        let l = NSTextField(labelWithString: s)
        l.frame = frame
        l.font = bold ? NSFont.boldSystemFont(ofSize: 13) : NSFont.systemFont(ofSize: 12)
        return l
    }

    func makeField(_ frame: NSRect, placeholder: String, value: String) -> NSTextField {
        let f = NSTextField(frame: frame)
        f.placeholderString = placeholder
        f.stringValue = value
        f.font = NSFont.systemFont(ofSize: 13)
        return f
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        let W: CGFloat = 380, H: CGFloat = 250
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: W, height: H),
                          styleMask: [.titled, .closable],
                          backing: .buffered, defer: false)
        window.title = "scrcpy 무선 페어링"
        let c = window.contentView!

        // 안내문
        let guide = """
        폰: 설정 > 개발자 옵션 > '무선 디버깅' 켜기
            > "페어링 코드로 기기 페어링" 터치
        화면에 뜨는 IP · 포트 · 6자리 코드를 입력하세요.
        """
        let g = makeLabel(guide, frame: NSRect(x: 20, y: H-92, width: W-40, height: 74))
        g.font = NSFont.systemFont(ofSize: 11)
        g.textColor = .secondaryLabelColor
        g.maximumNumberOfLines = 4
        c.addSubview(g)

        let lx: CGFloat = 20, fx: CGFloat = 70, fw: CGFloat = W-90
        // IP
        c.addSubview(makeLabel("IP", frame: NSRect(x: lx, y: H-128, width: 44, height: 22), bold: true))
        ipField = makeField(NSRect(x: fx, y: H-130, width: fw, height: 26), placeholder: "192.168.0.83", value: defIP)
        c.addSubview(ipField)
        // 포트
        c.addSubview(makeLabel("포트", frame: NSRect(x: lx, y: H-164, width: 44, height: 22), bold: true))
        portField = makeField(NSRect(x: fx, y: H-166, width: fw, height: 26), placeholder: "37115", value: defPort)
        c.addSubview(portField)
        // 코드
        c.addSubview(makeLabel("코드", frame: NSRect(x: lx, y: H-200, width: 44, height: 22), bold: true))
        codeField = makeField(NSRect(x: fx, y: H-202, width: fw, height: 26), placeholder: "6자리 페어링 코드", value: "")
        c.addSubview(codeField)

        // 버튼
        let cancel = NSButton(frame: NSRect(x: W-190, y: 16, width: 80, height: 32))
        cancel.title = "취소"; cancel.bezelStyle = .rounded
        cancel.target = self; cancel.action = #selector(onCancel)
        cancel.keyEquivalent = "\u{1b}" // Esc
        c.addSubview(cancel)

        let ok = NSButton(frame: NSRect(x: W-100, y: 16, width: 84, height: 32))
        ok.title = "연결"; ok.bezelStyle = .rounded
        ok.target = self; ok.action = #selector(onOK)
        ok.keyEquivalent = "\r" // Enter
        c.addSubview(ok)

        // 만든이 크레딧 (좌측 하단)
        let credit = makeLabel("openskill · 만든이 최주호\ngetinthere@naver.com",
                               frame: NSRect(x: 18, y: 8, width: 175, height: 32))
        credit.font = NSFont.systemFont(ofSize: 9)
        credit.textColor = .tertiaryLabelColor
        credit.maximumNumberOfLines = 2
        c.addSubview(credit)

        // 첫 포커스: 비어있는 첫 칸
        let first: NSTextField = defIP.isEmpty ? ipField : (defPort.isEmpty ? portField : codeField)
        window.makeFirstResponder(first)

        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func onOK() {
        let ip   = ipField.stringValue.trimmingCharacters(in: .whitespaces)
        let port = portField.stringValue.trimmingCharacters(in: .whitespaces)
        let code = codeField.stringValue.trimmingCharacters(in: .whitespaces)
        guard !ip.isEmpty, !port.isEmpty, !code.isEmpty else {
            NSSound.beep(); return
        }
        print("\(ip)\t\(port)\t\(code)")
        exit(0)
    }

    @objc func onCancel() { exit(1) }

    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }
    func windowWillClose(_ n: Notification) { exit(1) }
}

let delegate = Delegate()
app.delegate = delegate
app.run()
