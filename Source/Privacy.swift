import AppKit
import ApplicationServices
import Carbon

enum Privacy {
    static func prepare(_ support: URL) throws -> URL {
        let files = FileManager.default
        try files.createDirectory(at: support, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: support.path)
        let recordings = support.appendingPathComponent("Recordings", isDirectory: true)
        try files.createDirectory(at: recordings, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: recordings.path)
        // Only this app's files in its private directory; recover after a crash.
        for url in try files.contentsOfDirectory(at: recordings, includingPropertiesForKeys: nil) {
            if url.lastPathComponent.hasPrefix("localflow-") && url.pathExtension == "wav" { try files.removeItem(at: url) }
        }
        return recordings
    }

    static func isProtected(_ field: AXUIElement?) -> Bool {
        if IsSecureEventInputEnabled() { return true }
        guard let field else { return false }
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(field, kAXSubroleAttribute as CFString, &value) == .success else { return false }
        return (value as? String) == (kAXSecureTextFieldSubrole as String)
    }

}
