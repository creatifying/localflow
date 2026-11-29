import AppKit
import Darwin

if CommandLine.arguments.contains("--self-test") {
    let left = HoldKey.get(59), right = HoldKey.get(62)
    precondition(left.isDown(type: .flagsChanged, flags: CGEventFlags(rawValue: 0x40001)))
    precondition(!left.isDown(type: .flagsChanged, flags: CGEventFlags(rawValue: 0x42000)))
    precondition(right.isDown(type: .flagsChanged, flags: CGEventFlags(rawValue: 0x42000)))
    precondition(!right.isDown(type: .flagsChanged, flags: CGEventFlags(rawValue: 0x40001)))
    precondition(!left.isDown(type: .flagsChanged, flags: []))
    let f8 = HoldKey.get(100)
    precondition(f8.isDown(type: .keyDown, flags: []))
    precondition(!f8.isDown(type: .keyUp, flags: []))
    precondition(HoldKey.get(-1).id == 59)
    var presses = 0, releases = 0, cancels = 0
    let monitor = HotKeyMonitor()
    monitor.onPress = { presses += 1 }
    monitor.onRelease = { releases += 1 }
    monitor.onCancel = { cancels += 1 }
    func flags(_ code: Int64, _ raw: UInt64) {
        let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(code), keyDown: true)!
        event.type = .flagsChanged
        event.setIntegerValueField(.keyboardEventAutorepeat, value: 0)
        event.flags = CGEventFlags(rawValue: raw)
        monitor.receive(.flagsChanged, event)
    }
    func drain() { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
    flags(59, 0x40001)
    flags(59, 0x40001)
    flags(62, 0x42000)
    flags(59, 0x42000)
    precondition(presses == 0, "Callbacks must not block the event tap")
    drain()
    precondition(presses == 1 && releases == 1)
    flags(59, 0x40001)
    let escape = CGEvent(keyboardEventSource: nil, virtualKey: 53, keyDown: true)!
    escape.setIntegerValueField(.keyboardEventAutorepeat, value: 0)
    monitor.receive(.keyDown, escape)
    flags(59, 0)
    drain()
    precondition(presses == 2 && releases == 1 && cancels == 1)
    flags(59, 0x40001)
    monitor.stop()
    drain()
    precondition(presses == 2, "Stopped listeners must discard queued callbacks")
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("localflow-selftest-\(UUID().uuidString)")
    do {
        defer { try? FileManager.default.removeItem(at: directory) }
        let recordings = try Privacy.prepare(directory)
        for url in [directory, recordings] {
            let mode = try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as! NSNumber
            precondition(mode.intValue & 0o777 == 0o700)
        }
        let stale = recordings.appendingPathComponent("localflow-old.wav")
        let unrelated = recordings.appendingPathComponent("keep.txt")
        try Data("audio".utf8).write(to: stale)
        try Data("keep".utf8).write(to: unrelated)
        _ = try Privacy.prepare(directory)
        precondition(!FileManager.default.fileExists(atPath: stale.path))
        precondition(FileManager.default.fileExists(atPath: unrelated.path))
    } catch { fatalError("Private storage check failed: \(error)") }
    print("PASS: key isolation, async press/release, Escape, stopped-listener cancellation, private storage permissions and crash cleanup")
} else {
    let duplicates = NSRunningApplication.runningApplications(withBundleIdentifier: "com.localflow.dictation")
        .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
    if !duplicates.isEmpty { exit(0) }
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    signal(SIGTERM, SIG_IGN)
    signal(SIGINT, SIG_IGN)
    let terminate = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
    let interrupt = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
    terminate.setEventHandler { app.terminate(nil) }
    interrupt.setEventHandler { app.terminate(nil) }
    terminate.resume()
    interrupt.resume()
    withExtendedLifetime((terminate, interrupt)) { app.run() }
}
