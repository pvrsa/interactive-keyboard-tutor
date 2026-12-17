import Foundation
import Testing
@testable import KeyboardCore

@Suite("ProgressStoreTests")
struct ProgressStoreTests {
    private func makeTempStoreURL() -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("KeyboardHelperTests-\(UUID().uuidString)", isDirectory: true)
        return dir.appendingPathComponent("progress.json", isDirectory: false)
    }

    @Test("Save and load round-trip preserves schemaVersion, lesson progress, and settings")
    func roundTripSaveAndLoad() throws {
        let url = makeTempStoreURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }

        let store = ProgressStore(fileURL: url)
        #expect(store.load().settings.keyboardRange == .keys49)

        var progress = UserProgress()
        progress.settings.keyboardRange = .keys61
        progress.settings.strictness = .strict
        progress.settings.timingCalibrationOffsetMs = 15.0
        progress.recordAttempt(
            AttemptRecord(
                bpm: 85,
                mode: .exam,
                overallScore: 92.5,
                pitchScore: 95.0,
                timingScore: 88.75,
                passed: true,
                durationSeconds: 30
            ),
            lessonId: "m1-l1",
            exerciseId: "m1-l1-ex1"
        )
        progress.setManualPass(true, for: "m1-l2")

        try store.save(progress)
        let loaded = store.load()

        #expect(loaded.schemaVersion == 1)
        #expect(loaded.settings.keyboardRange == .keys61)
        #expect(loaded.settings.strictness == .strict)
        #expect(loaded.settings.timingCalibrationOffsetMs == 15.0)
        #expect(loaded.totalPracticeSeconds == 30)
        #expect(loaded.lessonProgress["m1-l1"]?.bestScore == 92.5)
        #expect(loaded.lessonProgress["m1-l1"]?.fastestPassedBpm == 85)
        #expect(loaded.lessonProgress["m1-l2"]?.status == .passed)
    }

    @Test("Corrupt JSON is backed up to progress.corrupt.<timestamp>.json and falls back to clean defaults")
    func corruptBackupAndFallback() throws {
        let url = makeTempStoreURL()
        let dir = url.deletingLastPathComponent()
        defer { try? FileManager.default.removeItem(at: dir) }

        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("{ invalid json !!!".utf8).write(to: url)

        let store = ProgressStore(fileURL: url)
        let recovered = store.load()

        #expect(recovered.schemaVersion == UserProgress.currentSchemaVersion)
        #expect(recovered.lessonProgress.isEmpty)
        #expect(recovered.settings.keyboardRange == .keys49)

        let files = try FileManager.default.contentsOfDirectory(atPath: dir.path)
        let hasBackup = files.contains { $0.hasPrefix("progress.corrupt.") && $0.hasSuffix(".json") }
        #expect(hasBackup == true)
    }
}
