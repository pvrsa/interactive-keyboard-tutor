import Foundation

/// Atomic JSON persistence store for `UserProgress` with schema versioning and corrupt-file backup.
public final class ProgressStore: Sendable {
    public let fileURL: URL

    /// Default storage path: `~/Library/Application Support/KeyboardHelper/progress.json`.
    public static var defaultFileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        return base
            .appendingPathComponent("KeyboardHelper", isDirectory: true)
            .appendingPathComponent("progress.json", isDirectory: false)
    }

    public init(fileURL: URL = ProgressStore.defaultFileURL) {
        self.fileURL = fileURL
    }

    /// Loads `UserProgress` from disk.
    /// If the file does not exist, returns clean defaults.
    /// If JSON decoding fails, backs up the corrupt file to `progress.corrupt.<timestamp>.json`
    /// and falls back to clean defaults.
    public func load() -> UserProgress {
        let fm = FileManager.default
        guard fm.fileExists(atPath: fileURL.path) else {
            return UserProgress()
        }

        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let decoded = try decoder.decode(UserProgress.self, from: data)
            if decoded.schemaVersion > UserProgress.currentSchemaVersion {
                // Preserve fields decoded from newer minor payloads while normalizing schemaVersion if needed.
                return decoded
            }
            return decoded
        } catch {
            backupCorruptFile()
            return UserProgress()
        }
    }

    /// Atomically writes `progress` to disk as pretty-printed ISO-8601 JSON.
    public func save(_ progress: UserProgress) throws {
        let fm = FileManager.default
        let dir = fileURL.deletingLastPathComponent()
        if !fm.fileExists(atPath: dir.path) {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        var normalized = progress
        normalized.schemaVersion = UserProgress.currentSchemaVersion

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(normalized)
        try data.write(to: fileURL, options: [.atomic])
    }

    private func backupCorruptFile() {
        let fm = FileManager.default
        let dir = fileURL.deletingLastPathComponent()
        let timestamp = Int(Date().timeIntervalSince1970)
        let backupName = "progress.corrupt.\(timestamp).json"
        var backupURL = dir.appendingPathComponent(backupName, isDirectory: false)

        if fm.fileExists(atPath: backupURL.path) {
            let uniqueName = "progress.corrupt.\(timestamp).\(UUID().uuidString.prefix(6)).json"
            backupURL = dir.appendingPathComponent(uniqueName, isDirectory: false)
        }

        try? fm.moveItem(at: fileURL, to: backupURL)
    }
}
