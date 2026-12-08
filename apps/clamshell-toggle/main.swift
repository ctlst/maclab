import AppKit

func run(_ path: String, _ arguments: [String]) -> (Int32, String) {
    let process = Process(), output = Pipe()
    process.executableURL = URL(fileURLWithPath: path)
    process.arguments = arguments
    process.standardOutput = output
    process.standardError = output
    do { try process.run() } catch { return (-1, "") }
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (process.terminationStatus, String(decoding: data, as: UTF8.self))
}

final class Toggle: NSObject {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    func state() -> Bool? {
        let (status, output) = run("/usr/bin/pmset", ["-g"])
        guard status == 0 else { return nil }
        guard let line = output.split(separator: "\n").first(where: {
            $0.split(whereSeparator: \.isWhitespace).first == "SleepDisabled"
        }) else { return false }
        return line.split(whereSeparator: \.isWhitespace).last == "1"
    }
    func refresh() {
        let label = state().map { $0 ? "On" : "Off" } ?? "?"
        item.button?.title = " " + label
        item.button?.image = NSImage(systemSymbolName: "laptopcomputer", accessibilityDescription: nil)
        item.button?.setAccessibilityLabel("Clamshell Toggle: " + label)
    }
    @objc func click() {
        guard let on = state() else { refresh(); NSSound.beep(); return }
        let value = on ? "0" : "1"
        if run("/usr/bin/sudo", ["-n", "/usr/bin/pmset", "-a", "disablesleep", value]).0 != 0 {
            NSAppleScript(source: "do shell script \"/usr/bin/pmset -a disablesleep \(value)\" with administrator privileges")?.executeAndReturnError(nil)
        }
        if state() != !on { NSSound.beep() }
        refresh()
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let toggle = Toggle()
toggle.item.button?.target = toggle
toggle.item.button?.action = #selector(Toggle.click)
toggle.refresh()
Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in toggle.refresh() }
app.run()
