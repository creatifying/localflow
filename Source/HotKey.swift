import AppKit
import CoreGraphics

struct HoldKey: Identifiable {
    let id: Int
    let name: String
    let deviceMask: UInt64
    static let choices: [HoldKey] = [
        .init(id: 59, name: "Left Control", deviceMask: 0x1),
        .init(id: 62, name: "Right Control", deviceMask: 0x2000),
        .init(id: 58, name: "Left Option", deviceMask: 0x20),
        .init(id: 61, name: "Right Option", deviceMask: 0x40),
        .init(id: 54, name: "Right Command", deviceMask: 0x10),
        .init(id: 97, name: "F6", deviceMask: 0),
        .init(id: 100, name: "F8", deviceMask: 0),
        .init(id: 101, name: "F9", deviceMask: 0),
    ]
    static func get(_ id: Int) -> HoldKey { choices.first { $0.id == id } ?? choices[0] }
    func isDown(type: CGEventType, flags: CGEventFlags) -> Bool {
        deviceMask == 0 ? type == .keyDown : flags.rawValue & deviceMask != 0
    }
}

final class HotKeyMonitor {
    var key = HoldKey.choices[0]
    var onPress: (() -> Void)?
    var onRelease: (() -> Void)?
    var onCancel: (() -> Void)?
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var held = false
    private var generation = 0

    func start() -> Bool {
        stop()
        let mask = (1 << CGEventType.flagsChanged.rawValue) |
            (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .listenOnly,
            eventsOfInterest: CGEventMask(mask), callback: { _, type, event, context in
                guard let context else { return Unmanaged.passUnretained(event) }
                let owner = Unmanaged<HotKeyMonitor>.fromOpaque(context).takeUnretainedValue()
                owner.receive(type, event)
                return Unmanaged.passUnretained(event)
            }, userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }
        self.tap = tap
        source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        generation += 1
        if let tap { CFMachPortInvalidate(tap) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        tap = nil
        source = nil
        held = false
    }

    private func deliver(_ callback: (() -> Void)?) {
        let token = generation
        // Never initialize audio, touch files or update UI inside the event
        // tap callback: macOS disables taps whose callbacks take too long.
        DispatchQueue.main.async { [weak self] in
            guard self?.generation == token else { return }
            callback?()
        }
    }

    func receive(_ type: CGEventType, _ event: CGEvent) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            held = false
            deliver(onCancel)
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return
        }
        let code = Int(event.getIntegerValueField(.keyboardEventKeycode))
        if type == .keyDown && code == 53 && held {
            held = false
            deliver(onCancel)
            return
        }
        guard code == key.id else { return }
        if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 { return }
        let down = key.isDown(type: type, flags: event.flags)
        if down && !held { held = true; deliver(onPress) }
        if !down && held { held = false; deliver(onRelease) }
    }
}
