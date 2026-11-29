import AppKit
import SwiftUI
import AVFoundation
import ApplicationServices
import ServiceManagement

final class AppController: NSObject, ObservableObject, AVAudioRecorderDelegate, NSWindowDelegate {
    @Published var status = "Starting…"
    @Published var detail = ""
    @Published var ready = false
    @Published var busy = false
    @Published var recording = false
    @Published var lastText = ""
    @Published var testText = ""
    @Published var accessibility = false
    @Published var microphone = false
    @Published var monitoring = false
    @Published var engineSleeping = false
    @Published var launchAtLogin = false
    @Published var loginInfo = ""
    private var inputPermission = false
    private var lastHotkeyEvent = "No hold-key event received yet"
    @Published var installing = false
    @Published var keyCode: Int = UserDefaults.standard.object(forKey: "holdKey") as? Int ?? 59 {
        didSet { UserDefaults.standard.set(keyCode, forKey: "holdKey"); hotkey.key = HoldKey.get(keyCode); updateIdleStatus(); updateMenu() }
    }
    @Published var model: String = UserDefaults.standard.string(forKey: "model") ?? "base" {
        didSet { UserDefaults.standard.set(model, forKey: "model"); if oldValue != model { loadEngine(allowDownload: true) } }
    }
    @Published var language: String = UserDefaults.standard.string(forKey: "language") ?? "" {
        didSet { UserDefaults.standard.set(language, forKey: "language") }
    }
    @Published var sendReturn = UserDefaults.standard.bool(forKey: "sendReturn") {
        didSet { UserDefaults.standard.set(sendReturn, forKey: "sendReturn") }
    }
    let hotkey = HotKeyMonitor()
    let backend: Backend
    private var statusItem: NSStatusItem!
    private var window: NSWindow?
    private var overlay: NSPanel?
    private var recorder: AVAudioRecorder?
    private var audioURL: URL?
    private var targetPID: pid_t?
    private var targetApplication = ""
    private var targetField: AXUIElement?
    private var requestID: UUID?
    private var recordingLimit: Timer?
    private var permissionTimer: Timer?
    private var idleTimer: Timer?
    private var transcriptExpiry: Timer?
    private var recordingsDirectory: URL?
    private var storageError: String?
    private var lastDiagnosticState: Data?
    private var setupTask: Process?
    private var setupPipe: Pipe?
    private var transcriptionLimit: Timer?
    private var restoreClipboard: (() -> Void)?
    private var clipboardRevision: Int?
    private var shuttingDown = false
    private var pendingPowerRefresh = false

    override init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("LocalFlow")
        backend = Backend(support: support, resources: Bundle.main.resourceURL!)
        super.init()
        do { recordingsDirectory = try Privacy.prepare(support) }
        catch { storageError = error.localizedDescription }
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        hotkey.key = HoldKey.get(keyCode)
        hotkey.onPress = { [weak self] in
            self?.refreshPermissions()
            self?.lastHotkeyEvent = "Hold key pressed"
            self?.writeDiagnostics()
            self?.startRecording()
        }
        hotkey.onRelease = { [weak self] in
            self?.lastHotkeyEvent = "Hold key released"
            self?.writeDiagnostics()
            self?.finishRecording()
        }
        hotkey.onCancel = { [weak self] in self?.cancelRecording() }
        backend.onMessage = { [weak self] message in self?.receive(message) }
        backend.onExit = { [weak self] message in
            guard let self, !self.shuttingDown else { return }
            self.resetAudio()
            self.ready = false
            self.busy = false
            self.showState("Engine unavailable", message)
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(willSleep), name: NSNotification.Name("com.apple.screenIsLocked"), object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(becameActive), name: NSApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(powerChanged), name: .NSProcessInfoPowerStateDidChange, object: nil)
        refreshPermissions()
        configureLoginOnce()
        loadEngine()
        updateMenu()
        if !UserDefaults.standard.bool(forKey: "hasOpened") || !accessibility || !microphone || !monitoring || !backend.installed {
            showSettings()
            UserDefaults.standard.set(true, forKey: "hasOpened")
        }
    }

    func refreshPermissions() {
        let before = [accessibility, microphone, monitoring, inputPermission]
        accessibility = AXIsProcessTrusted()
        microphone = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        inputPermission = CGPreflightListenEventAccess()
        // An Accessibility grant can also authorize the event tap. Test the
        // actual listener instead of requiring both preflight checks to pass.
        if (accessibility || inputPermission) && !monitoring { monitoring = hotkey.start() }
        if !accessibility && !inputPermission && monitoring {
            hotkey.stop()
            monitoring = false
            cancelRecording()
        }
        if before != [accessibility, microphone, monitoring, inputPermission] { updateIdleStatus() }
        if microphone && accessibility && monitoring { permissionTimer?.invalidate(); permissionTimer = nil }
        writeDiagnostics()
    }

    private func watchPermissionsWhileVisible() {
        permissionTimer?.invalidate()
        permissionTimer = nil
        guard window?.isVisible == true, !(microphone && accessibility && monitoring) else { return }
        let timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.refreshPermissions() }
        timer.tolerance = 1
        permissionTimer = timer
    }
    @objc private func becameActive() { refreshPermissions(); refreshLoginStatus(); watchPermissionsWhileVisible() }
    @objc private func didWake() { refreshPermissions(); updateIdleStatus() }
    @objc private func powerChanged() {
        if busy { pendingPowerRefresh = true }
        else if ready { suspendEngine() }
    }
    private func configureLoginOnce() {
        if !UserDefaults.standard.bool(forKey: "loginConfigured") && Bundle.main.bundleURL.path == "/Applications/LocalFlow.app" {
            setLaunchAtLogin(true)
        } else { refreshLoginStatus() }
    }
    func setLaunchAtLogin(_ enabled: Bool) {
        UserDefaults.standard.set(true, forKey: "loginConfigured")
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled && SMAppService.mainApp.status != .requiresApproval { try SMAppService.mainApp.register() }
            } else if SMAppService.mainApp.status != .notRegistered { try SMAppService.mainApp.unregister() }
            refreshLoginStatus()
        } catch {
            refreshLoginStatus()
            loginInfo = "Login setup: \(error.localizedDescription)"
            writeDiagnostics()
        }
    }
    private func refreshLoginStatus() {
        let state = SMAppService.mainApp.status
        launchAtLogin = state == .enabled || state == .requiresApproval
        loginInfo = state == .requiresApproval ? "Approve LocalFlow in Login Items" : (state == .enabled ? "Opens quietly at login" : "")
        writeDiagnostics()
    }
    func openLoginSettings() { SMAppService.openSystemSettingsLoginItems() }

    private func suspendEngine() {
        guard !busy, backend.installed else { return }
        idleTimer?.invalidate()
        idleTimer = nil
        backend.stop()
        ready = false
        engineSleeping = true
        updateIdleStatus()
    }

    private func updateIdleStatus() {
        guard (ready || engineSleeping), !busy, !installing else { return }
        if let storageError {
            showState("Private storage unavailable", storageError)
        } else if !microphone {
            showState("Allow Microphone", "The model is installed. Click Allow next to Microphone below.")
        } else if !accessibility {
            showState("Allow Accessibility", "The model is installed. Enable LocalFlow in System Settings → Privacy & Security → Accessibility.")
        } else if !monitoring {
            showState("Keyboard access needed", "Enable LocalFlow in Input Monitoring, then quit and reopen LocalFlow if macOS asks.")
        } else {
            showState("Ready", engineSleeping ? "Energy saving: the model wakes when you dictate." : "Hold \(HoldKey.get(keyCode).name) to speak. Release to paste.")
        }
    }

    // Diagnostic state contains no audio, transcripts or other keystrokes.
    private func writeDiagnostics() {
        let state: [String: Any] = [
            "pid": ProcessInfo.processInfo.processIdentifier,
            "runtimeInstalled": backend.installed, "model": model,
            "modelLoaded": ready, "microphone": microphone,
            "accessibility": accessibility, "inputMonitoringPermission": inputPermission,
            "keyboardListenerRunning": monitoring,
            "holdKey": HoldKey.get(keyCode).name, "lastHotkeyEvent": lastHotkeyEvent,
            "recording": recording, "busy": busy, "status": status,
            "engineSleeping": engineSleeping, "launchAtLogin": launchAtLogin,
            "loginStatus": SMAppService.mainApp.status.rawValue, "loginInfo": loginInfo,
            "inferenceThreads": ProcessInfo.processInfo.isLowPowerModeEnabled ? 1 : 2,
            "settingsPermissionPoll": permissionTimer != nil,
            "eventPostingPermission": CGPreflightPostEventAccess(),
            "targetApplication": targetApplication,
            "insertionMethod": "targeted-paste",
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: state, options: [.prettyPrinted, .sortedKeys]) else { return }
        guard data != lastDiagnosticState else { return }
        lastDiagnosticState = data
        try? FileManager.default.createDirectory(at: backend.support, withIntermediateDirectories: true)
        try? data.write(to: backend.support.appendingPathComponent("status.json"), options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backend.support.appendingPathComponent("status.json").path)
    }

    func requestMicrophone() {
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            AVCaptureDevice.requestAccess(for: .audio) { [weak self] _ in DispatchQueue.main.async { self?.refreshPermissions() } }
        } else { openPrivacy("Microphone") }
    }
    func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        openPrivacy("Accessibility")
    }
    func requestMonitoring() {
        _ = CGRequestListenEventAccess()
        openPrivacy("ListenEvent")
    }
    private func openPrivacy(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_\(pane)") { NSWorkspace.shared.open(url) }
    }

    func install() {
        guard !installing, !busy else { return }
        installing = true
        ready = false
        showState("Setting up…", "Downloading Python and faster-whisper. This is needed only once.")
        let task = Process(), pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: "/bin/bash")
        task.arguments = [backend.resources.appendingPathComponent("setup.sh").path, backend.support.path]
        task.standardOutput = pipe
        task.standardError = pipe
        setupPipe = pipe
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else { handle.readabilityHandler = nil; return }
            guard let text = String(data: data, encoding: .utf8) else { return }
            DispatchQueue.main.async {
                self?.detail = String(text.trimmingCharacters(in: .whitespacesAndNewlines).suffix(400))
            }
        }
        task.terminationHandler = { [weak self] process in
            DispatchQueue.main.async {
                guard let self else { return }
                self.installing = false
                self.setupTask = nil
                if process.terminationStatus == 0 { self.loadEngine(allowDownload: true) }
                else { self.showState("Setup failed", "\(self.detail)\nClick Set up local model to retry.") }
            }
        }
        setupTask = task
        do { try task.run() }
        catch { installing = false; showState("Setup failed", error.localizedDescription) }
    }

    func loadEngine(allowDownload: Bool = false) {
        guard !busy, !installing else { return }
        ready = false
        engineSleeping = false
        if !backend.installed { showState("One-time setup", "Install the local engine, then allow microphone and keyboard access below."); return }
        showState("Loading model…", allowDownload ? "Downloading the selected model if needed." : "Loading your cached model offline.")
        do { try backend.start(model: model, allowDownload: allowDownload) }
        catch { showState("Could not start engine", error.localizedDescription) }
    }

    private func receive(_ message: [String: Any]) {
        switch message["type"] as? String {
        case "ready":
            ready = true
            updateIdleStatus()
        case "result", "error":
            guard let id = message["id"] as? String, id == requestID?.uuidString else { return }
            transcriptionLimit?.invalidate()
            transcriptionLimit = nil
            requestID = nil
            removeAudioFile()
            if let text = message["text"] as? String, !text.isEmpty {
                lastText = text
                transcriptExpiry?.invalidate()
                transcriptExpiry = Timer.scheduledTimer(withTimeInterval: 300, repeats: false) { [weak self] _ in self?.clearTranscript() }
                showState("Pasting…", "")
                pasteWhenReleased(text, attempts: 40)
            } else {
                busy = false
                hideOverlay()
                if message["type"] as? String == "error" {
                    showState("Transcription failed", message["message"] as? String ?? "Try again.")
                } else { showState("No speech detected", "Hold the key and speak again.") }
            }
        case "fatal":
            ready = false
            busy = false
            resetAudio()
            showState("Model could not load", message["message"] as? String ?? "Open the engine log for details.")
        default: break
        }
    }

    private func startRecording() {
        guard (ready || engineSleeping), !busy, !installing else { return }
        guard microphone, accessibility, monitoring else {
            showState("Permissions needed", "Open Settings from the menu bar to finish setup.")
            return
        }
        guard let app = NSWorkspace.shared.frontmostApplication else { return }
        targetPID = app.processIdentifier
        targetApplication = app.bundleIdentifier ?? app.localizedName ?? ""
        targetField = focusedField(app.processIdentifier)
        guard !Privacy.isProtected(targetField) else { showState("Protected field", "Dictation is paused for password fields and Secure Keyboard Entry."); return }
        guard let recordingsDirectory else { showState("Private storage unavailable", storageError ?? "Could not create the private recording directory."); return }
        if engineSleeping { loadEngine() }
        let url = recordingsDirectory.appendingPathComponent("localflow-\(UUID().uuidString).wav")
        do {
            guard FileManager.default.createFile(atPath: url.path, contents: nil, attributes: [.posixPermissions: 0o600]) else {
                throw NSError(domain: "LocalFlow", code: 3, userInfo: [NSLocalizedDescriptionKey: "Could not create a private recording file."])
            }
            let audio = try AVAudioRecorder(url: url, settings: [
                AVFormatIDKey: Int(kAudioFormatLinearPCM), AVSampleRateKey: 16000.0,
                AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
            ])
            audio.delegate = self
            audio.isMeteringEnabled = true
            guard audio.prepareToRecord(), audio.record() else {
                throw NSError(domain: "LocalFlow", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not start the microphone. Check your input device in System Settings."])
            }
            audioURL = url
            recorder = audio
            busy = true
            recording = true
            showState("Listening…", "Release to paste · Esc to cancel")
            showOverlay("Listening · release to paste", recording: true)
            recordingLimit = Timer.scheduledTimer(withTimeInterval: 120, repeats: false) { [weak self] _ in self?.finishRecording() }
        } catch {
            try? FileManager.default.removeItem(at: url)
            showState("Microphone unavailable", error.localizedDescription)
        }
    }

    private func finishRecording() {
        guard recording, let recorder, let url = audioURL else { return }
        let duration = recorder.currentTime
        recorder.stop()
        self.recorder = nil
        recording = false
        recordingLimit?.invalidate()
        if duration < 0.2 { resetAudio(); busy = false; showState("Ready", "Hold the key a little longer to dictate."); return }
        let id = UUID()
        requestID = id
        showState("Transcribing…", "Running faster-whisper on your Mac.")
        showOverlay("Transcribing on your Mac…", recording: false)
        do {
            try backend.transcribe(path: url, id: id, language: language)
            transcriptionLimit = Timer.scheduledTimer(withTimeInterval: 180, repeats: false) { [weak self] _ in
                guard let self, self.requestID == id else { return }
                self.backend.stop()
                self.ready = false
                self.busy = false
                self.resetAudio()
                self.showState("Transcription timed out", "Click Reload engine and try a shorter recording.")
            }
        } catch { resetAudio(); busy = false; showState("Transcription failed", error.localizedDescription) }
    }

    private func cancelRecording() {
        guard recording else { return }
        resetAudio()
        busy = false
        showState("Cancelled", "Hold \(HoldKey.get(keyCode).name) to try again.")
    }
    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        resetAudio()
        busy = false
        showState("Recording failed", error?.localizedDescription ?? "Check the selected microphone.")
    }
    @objc private func willSleep() {
        resetAudio()
        busy = false
        clearTranscript()
        suspendEngine()
    }
    private func resetAudio() {
        recordingLimit?.invalidate()
        transcriptionLimit?.invalidate()
        requestID = nil
        recorder?.stop()
        recorder = nil
        recording = false
        removeAudioFile()
        hideOverlay()
    }
    private func removeAudioFile() {
        if let audioURL { try? FileManager.default.removeItem(at: audioURL) }
        audioURL = nil
    }

    private func focusedField(_ pid: pid_t) -> AXUIElement? {
        var value: CFTypeRef?
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.3)
        guard AXUIElementCopyAttributeValue(app, kAXFocusedUIElementAttribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        let field = value as! AXUIElement
        AXUIElementSetMessagingTimeout(field, 0.3)
        return field
    }
    private func sameTarget() -> Bool {
        guard let targetPID, NSWorkspace.shared.frontmostApplication?.processIdentifier == targetPID else { return false }
        // Browser/Electron editors can recreate their accessibility element
        // while retaining focus. Route to the original foreground application;
        // its focused control is responsible for handling the normal paste.
        return true
    }
    private func pasteWhenReleased(_ text: String, attempts: Int) {
        guard !shuttingDown, busy else { return }
        let modifiers = CGEventSource.flagsState(.combinedSessionState).intersection([.maskControl, .maskAlternate, .maskCommand, .maskShift])
        if !modifiers.isEmpty && attempts > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.pasteWhenReleased(text, attempts: attempts - 1) }
            return
        }
        busy = false
        hideOverlay()
        guard modifiers.isEmpty, sameTarget(), AXIsProcessTrusted(), let targetPID,
              !Privacy.isProtected(focusedField(targetPID)) else {
            showState("Transcript saved", "Focus changed or a modifier is still held. Copy the last transcript below.")
            return
        }
        guard CGPreflightPostEventAccess() else {
            showState("Typing permission needed", "Enable LocalFlow in Accessibility, then reopen it. Your transcript is available to Copy.")
            return
        }
        let pasteboard = NSPasteboard.general
        restoreClipboard?()
        restoreClipboard = nil
        let oldItems: [NSPasteboardItem] = (pasteboard.pasteboardItems ?? []).map { old in
            let copy = NSPasteboardItem()
            for type in old.types { if let data = old.data(forType: type) { copy.setData(data, forType: type) } }
            return copy
        }
        pasteboard.clearContents()
        let item = NSPasteboardItem()
        item.setString(text, forType: .string)
        item.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType"))
        item.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
        pasteboard.writeObjects([item])
        let revision = pasteboard.changeCount
        let source = CGEventSource(stateID: .hidSystemState)
        let down = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: 9, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.postToPid(targetPID)
        up?.postToPid(targetPID)
        if sendReturn { pressReturnSoon() }
        let restore = {
            if pasteboard.changeCount == revision {
                pasteboard.clearContents()
                pasteboard.writeObjects(oldItems)
            }
        }
        restoreClipboard = restore
        clipboardRevision = revision
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            guard let self, self.clipboardRevision == revision else { return }
            restore()
            self.restoreClipboard = nil
            self.clipboardRevision = nil
        }
        showState("Ready", "Hold \(HoldKey.get(keyCode).name) to speak again.")
    }

    private func pressReturnSoon() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard let self, !self.shuttingDown, !self.busy, self.sameTarget(), let targetPID = self.targetPID,
                  !Privacy.isProtected(self.focusedField(targetPID)), CGEventSource.flagsState(.combinedSessionState).intersection([.maskControl, .maskAlternate, .maskCommand, .maskShift]).isEmpty else { return }
            let source = CGEventSource(stateID: .hidSystemState)
            CGEvent(keyboardEventSource: source, virtualKey: 36, keyDown: true)?.postToPid(targetPID)
            CGEvent(keyboardEventSource: source, virtualKey: 36, keyDown: false)?.postToPid(targetPID)
        }
    }

    func clearTranscript() {
        transcriptExpiry?.invalidate()
        transcriptExpiry = nil
        lastText = ""
        testText = ""
        updateMenu()
    }

    func copyLast() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(lastText, forType: .string)
    }
    func openLog() { NSWorkspace.shared.open(backend.logURL) }
    private func showState(_ title: String, _ message: String) {
        if !busy && ready && pendingPowerRefresh && !shuttingDown {
            pendingPowerRefresh = false
            suspendEngine()
            return
        }
        status = title
        detail = message
        idleTimer?.invalidate()
        idleTimer = nil
        if ready && !busy && !shuttingDown {
            let timer = Timer.scheduledTimer(withTimeInterval: 600, repeats: false) { [weak self] _ in self?.suspendEngine() }
            timer.tolerance = 30
            idleTimer = timer
        }
        updateMenu()
        writeDiagnostics()
    }
    private func updateMenu() {
        let symbol = recording ? "mic.fill" : (busy ? "ellipsis.circle" : "waveform")
        statusItem.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "LocalFlow: \(status)")
        statusItem.button?.contentTintColor = recording ? .systemRed : nil
        statusItem.button?.toolTip = "LocalFlow · \(status)"
        let menu = NSMenu()
        menu.addItem(withTitle: "LocalFlow · \(status)", action: nil, keyEquivalent: "")
        menu.addItem(withTitle: "Hold \(HoldKey.get(keyCode).name) to dictate", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        let settings = menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        let copy = menu.addItem(withTitle: "Copy Last Transcript", action: #selector(copyFromMenu), keyEquivalent: "")
        copy.target = self
        copy.isEnabled = !lastText.isEmpty
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit LocalFlow", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
    }
    @objc private func copyFromMenu() { copyLast() }
    @objc func showSettings() {
        if window == nil {
            let view = SettingsView(app: self)
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 680), styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
            window.title = "LocalFlow"
            window.contentView = NSHostingView(rootView: view)
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        refreshPermissions()
        refreshLoginStatus()
        watchPermissionsWhileVisible()
    }
    func windowWillClose(_ notification: Notification) {
        permissionTimer?.invalidate()
        permissionTimer = nil
        writeDiagnostics()
    }
    private func showOverlay(_ text: String, recording: Bool) {
        if overlay == nil {
            let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 300, height: 46), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.ignoresMouseEvents = true
            overlay = panel
        }
        overlay?.contentView = NSHostingView(rootView: DictationOverlay(recording: recording, text: text, level: { [weak self] in
            guard let recorder = self?.recorder, recorder.isRecording else { return 0 }
            recorder.updateMeters()
            return min(1, max(0, (Double(recorder.averagePower(forChannel: 0)) + 55) / 45))
        }))
        let screen = NSScreen.screens.first { NSMouseInRect(NSEvent.mouseLocation, $0.frame, false) } ?? NSScreen.main
        if let frame = screen?.visibleFrame { overlay?.setFrameOrigin(NSPoint(x: frame.midX - 150, y: frame.minY + 42)) }
        overlay?.orderFrontRegardless()
    }
    private func hideOverlay() {
        overlay?.orderOut(nil)
        // Release TimelineView as soon as the overlay disappears: no hidden
        // animations, meter polling, or animation wakeups while idle.
        overlay?.contentView = nil
    }
    func shutdown() {
        shuttingDown = true
        permissionTimer?.invalidate()
        idleTimer?.invalidate()
        transcriptExpiry?.invalidate()
        hotkey.stop()
        resetAudio()
        backend.stop()
        restoreClipboard?()
        setupTask?.terminate()
        lastText = ""
        testText = ""
        ready = false
        monitoring = false
        showState("Stopped", "")
    }
}

struct SettingsView: View {
    @ObservedObject var app: AppController
    var body: some View {
        ScrollView {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: "waveform").font(.system(size: 30)).foregroundStyle(.mint)
                VStack(alignment: .leading, spacing: 3) {
                    Text("LocalFlow").font(.system(size: 26, weight: .semibold))
                    Text("Hold. Speak. Release.").foregroundStyle(.secondary)
                }
                Spacer()
                Circle().fill(app.recording ? .red : ((app.ready || app.engineSleeping) && app.microphone && app.accessibility && app.monitoring ? .green : .orange)).frame(width: 9, height: 9)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text(app.status).font(.headline)
                Text(app.detail).font(.system(size: 12)).foregroundStyle(.secondary).lineLimit(4).textSelection(.enabled)
            }.frame(maxWidth: .infinity, minHeight: 62, alignment: .leading).padding(12)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
            if !app.backend.installed || app.installing || app.status == "Setup failed" {
                Button(app.installing ? "Setting up…" : "Set up local model") { app.install() }
                    .buttonStyle(.borderedProminent).tint(.teal).disabled(app.installing)
            }
            VStack(spacing: 12) {
                Picker("Hold key", selection: $app.keyCode) { ForEach(HoldKey.choices) { Text($0.name).tag($0.id) } }
                Picker("Model", selection: $app.model) {
                    Text("Tiny · fastest").tag("tiny")
                    Text("Base · balanced").tag("base")
                    Text("Small · more accurate").tag("small")
                }
                Picker("Language", selection: $app.language) {
                    Text("Detect automatically").tag("")
                    Text("English").tag("en")
                    Text("Hindi").tag("hi")
                    Text("Spanish").tag("es")
                    Text("French").tag("fr")
                    Text("German").tag("de")
                }
                Toggle("Press Return after pasting", isOn: $app.sendReturn).font(.system(size: 12))
                Toggle("Open at login", isOn: Binding(get: { app.launchAtLogin }, set: { app.setLaunchAtLogin($0) })).font(.system(size: 12))
                if !app.loginInfo.isEmpty {
                    HStack {
                        Text(app.loginInfo).font(.system(size: 11)).foregroundStyle(.secondary)
                        Spacer()
                        if app.loginInfo != "Opens quietly at login" { Button("Login Items") { app.openLoginSettings() }.controlSize(.small) }
                    }
                }
            }.disabled(app.busy || app.installing)
            Divider()
            VStack(alignment: .leading, spacing: 9) {
                Text("PERMISSIONS").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                permission("Microphone", granted: app.microphone, action: app.requestMicrophone)
                permission("Accessibility", granted: app.accessibility, action: app.requestAccessibility)
                permission("Input Monitoring", granted: app.monitoring, action: app.requestMonitoring)
            }
            TextField("Click here, then hold \(HoldKey.get(app.keyCode).name) to test", text: $app.testText)
                .textFieldStyle(.roundedBorder)
            if !app.ready && !app.engineSleeping && app.backend.installed && !app.busy && !app.installing {
                Button("Download / repair model") { app.loadEngine(allowDownload: true) }
            }
            if !app.lastText.isEmpty {
                HStack {
                    Text("Last transcript").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary)
                    Spacer()
                    Button("Copy") { app.copyLast() }.controlSize(.small)
                    Button("Clear") { app.clearTranscript() }.controlSize(.small)
                }
                ScrollView { Text(app.lastText).font(.system(size: 12)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }.frame(height: 52)
            }
            Spacer(minLength: 0)
            HStack {
                Text("Local audio. Local model.").font(.system(size: 11)).foregroundStyle(.secondary)
                Spacer()
                Button("Reload engine") { app.loadEngine() }.disabled(app.busy || app.installing || !app.backend.installed)
                Button { app.openLog() } label: { Image(systemName: "doc.text") }.help("Open engine log")
            }.controlSize(.small)
        }.padding(24)
        }.frame(width: 440, height: 680)
    }
    private func permission(_ name: String, granted: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            Image(systemName: granted ? "checkmark.circle.fill" : "circle").foregroundStyle(granted ? .green : .secondary)
            Text(name).font(.system(size: 12))
            Spacer()
            if !granted { Button("Allow", action: action).controlSize(.small) }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var controller: AppController?
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let menu = NSMenu()
        let root = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit LocalFlow", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        root.submenu = appMenu
        menu.addItem(root)
        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        menu.addItem(editItem)
        NSApp.mainMenu = menu
        controller = AppController()
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        controller?.showSettings()
        return true
    }
    func applicationWillTerminate(_ notification: Notification) { controller?.shutdown() }
}
