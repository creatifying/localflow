import Foundation

final class Backend {
    var onMessage: (([String: Any]) -> Void)?
    var onExit: ((String) -> Void)?
    private var process: Process?
    private var input: Pipe?
    private var output: Pipe?
    private var generation = UUID()
    let support: URL
    let resources: URL

    init(support: URL, resources: URL) {
        self.support = support
        self.resources = resources
    }
    var installed: Bool {
        FileManager.default.isExecutableFile(atPath: support.appendingPathComponent("venv/bin/python").path) &&
            FileManager.default.fileExists(atPath: support.appendingPathComponent("runtime-ready-v1").path)
    }
    var logURL: URL { support.appendingPathComponent("engine.log") }

    func start(model: String, allowDownload: Bool = false) throws {
        stop()
        let token = generation
        let task = Process()
        task.qualityOfService = .utility
        task.executableURL = support.appendingPathComponent("venv/bin/python")
        let threads = ProcessInfo.processInfo.isLowPowerModeEnabled ? 1 : 2
        task.arguments = ["-I", "-u", resources.appendingPathComponent("worker.py").path,
                          "--model", model, "--cache", support.appendingPathComponent("models").path,
                          "--threads", String(threads)] + (allowDownload ? ["--allow-download"] : [])
        var environment = ProcessInfo.processInfo.environment
        environment["PYTHONUNBUFFERED"] = "1"
        environment["HF_HUB_DISABLE_TELEMETRY"] = "1"
        environment["HF_HUB_DISABLE_PROGRESS_BARS"] = "1"
        environment["DO_NOT_TRACK"] = "1"
        environment["OMP_NUM_THREADS"] = String(threads)
        environment["OMP_WAIT_POLICY"] = "PASSIVE"
        environment["KMP_BLOCKTIME"] = "0"
        environment["VECLIB_MAXIMUM_THREADS"] = String(threads)
        environment["TOKENIZERS_PARALLELISM"] = "false"
        environment["HF_HUB_OFFLINE"] = allowDownload ? "0" : "1"
        task.environment = environment
        let stdin = Pipe(), stdout = Pipe()
        task.standardInput = stdin
        task.standardOutput = stdout
        try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: logURL.path, contents: nil)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: logURL.path)
        let log = try FileHandle(forWritingTo: logURL)
        task.standardError = log
        input = stdin
        output = stdout
        var pending = Data()
        stdout.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let bytes = handle.availableData
            guard !bytes.isEmpty else { handle.readabilityHandler = nil; return }
            pending.append(bytes)
            while let newline = pending.firstIndex(of: 10) {
                let line = Data(pending[..<newline])
                pending.removeSubrange(...newline)
                guard let message = try? JSONSerialization.jsonObject(with: line) as? [String: Any] else { continue }
                DispatchQueue.main.async {
                    guard let self, self.generation == token else { return }
                    self.onMessage?(message)
                }
            }
        }
        task.terminationHandler = { [weak self] task in
            try? log.close()
            DispatchQueue.main.async {
                guard let self, self.generation == token else { return }
                self.onExit?("Engine stopped (\(task.terminationStatus)). Open the engine log and try Reload engine.")
            }
        }
        process = task
        try task.run()
    }

    func transcribe(path: URL, id: UUID, language: String) throws {
        guard process?.isRunning == true, let input else {
            throw NSError(domain: "LocalFlow", code: 1, userInfo: [NSLocalizedDescriptionKey: "The local engine is not running."])
        }
        var data = try JSONSerialization.data(withJSONObject: ["path": path.path, "id": id.uuidString, "language": language])
        data.append(10)
        try input.fileHandleForWriting.write(contentsOf: data)
    }

    func stop() {
        generation = UUID()
        output?.fileHandleForReading.readabilityHandler = nil
        try? input?.fileHandleForWriting.close()
        if process?.isRunning == true { process?.terminate() }
        process = nil
        input = nil
        output = nil
    }
}
