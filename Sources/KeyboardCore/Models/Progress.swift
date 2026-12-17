import Foundation

/// Practice session evaluation mode.
public enum PracticeMode: String, CaseIterable, Codable, Sendable, Hashable {
    case warmup
    case exam

    public var displayName: String {
        switch self {
        case .warmup: return "Warmup"
        case .exam: return "Exam"
        }
    }
}

/// Chord attack grouping window strictness presets.
public enum StrictnessPreset: String, CaseIterable, Codable, Sendable, Hashable {
    case relaxed
    case standard
    case strict

    /// Maximum spread in milliseconds between notes belonging to the same chord attack.
    public var chordGroupingWindowMs: Double {
        switch self {
        case .relaxed: return 120.0
        case .standard: return 95.0
        case .strict: return 70.0
        }
    }

    public var displayName: String {
        switch self {
        case .relaxed: return "Relaxed (120 ms)"
        case .standard: return "Standard (95 ms)"
        case .strict: return "Strict (70 ms)"
        }
    }
}

/// Recorded score for a completed drill attempt.
public struct AttemptRecord: Identifiable, Codable, Sendable, Hashable {
    public let id: UUID
    public let date: Date
    public let bpm: Int
    public let mode: PracticeMode
    public let overallScore: Double
    public let pitchScore: Double
    public let timingScore: Double
    public let passed: Bool
    public let durationSeconds: TimeInterval

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        bpm: Int,
        mode: PracticeMode,
        overallScore: Double,
        pitchScore: Double,
        timingScore: Double,
        passed: Bool,
        durationSeconds: TimeInterval = 0
    ) {
        self.id = id
        self.date = date
        self.bpm = bpm
        self.mode = mode
        self.overallScore = overallScore
        self.pitchScore = pitchScore
        self.timingScore = timingScore
        self.passed = passed
        self.durationSeconds = durationSeconds
    }
}

/// Accumulated progress for a single `ExerciseSpec`.
public struct ExerciseProgress: Codable, Sendable, Hashable {
    public let exerciseId: String
    public var passed: Bool
    public var bestScore: Double
    public var fastestPassedBpm: Int
    public var attempts: [AttemptRecord]

    public init(
        exerciseId: String,
        passed: Bool = false,
        bestScore: Double = 0,
        fastestPassedBpm: Int = 0,
        attempts: [AttemptRecord] = []
    ) {
        self.exerciseId = exerciseId
        self.passed = passed
        self.bestScore = bestScore
        self.fastestPassedBpm = fastestPassedBpm
        self.attempts = attempts
    }

    /// Records a new attempt and updates `bestScore`, `passed`, and `fastestPassedBpm`.
    public mutating func record(_ attempt: AttemptRecord) {
        attempts.append(attempt)
        if attempt.overallScore > bestScore {
            bestScore = attempt.overallScore
        }
        if attempt.mode == .exam && attempt.passed {
            passed = true
            if attempt.bpm > fastestPassedBpm {
                fastestPassedBpm = attempt.bpm
            }
        }
    }
}

/// Computed completion status of a lesson.
public enum LessonStatus: String, Codable, Sendable, Hashable {
    case notStarted
    case inProgress
    case passed
}

/// Per-lesson completion tracking supporting multi-exercise passes and manual override.
public struct LessonProgress: Codable, Sendable, Hashable {
    public let lessonId: String
    public var exerciseProgress: [String: ExerciseProgress]
    public var manuallyMarkedPassed: Bool

    public init(
        lessonId: String,
        exerciseProgress: [String: ExerciseProgress] = [:],
        manuallyMarkedPassed: Bool = false
    ) {
        self.lessonId = lessonId
        self.exerciseProgress = exerciseProgress
        self.manuallyMarkedPassed = manuallyMarkedPassed
    }

    /// Computed status based on recorded exercises and manual pass override.
    public var status: LessonStatus {
        if manuallyMarkedPassed {
            return .passed
        }
        if !exerciseProgress.isEmpty && exerciseProgress.values.allSatisfy(\.passed) {
            return .passed
        }
        if !exerciseProgress.isEmpty {
            return .inProgress
        }
        return .notStarted
    }

    /// Lesson-aware status verifying that every exercise in `lesson.exercises` has passed.
    public func status(for lesson: Lesson) -> LessonStatus {
        if manuallyMarkedPassed {
            return .passed
        }
        if !lesson.exercises.isEmpty &&
            lesson.exercises.allSatisfy({ exerciseProgress[$0.id]?.passed == true }) {
            return .passed
        }
        if !exerciseProgress.isEmpty {
            return .inProgress
        }
        return .notStarted
    }

    /// Highest score achieved across any exercise in this lesson.
    public var bestScore: Double {
        exerciseProgress.values.map(\.bestScore).max() ?? 0
    }

    /// Fastest BPM at which an exercise in this lesson was passed.
    public var fastestPassedBpm: Int {
        exerciseProgress.values.map(\.fastestPassedBpm).max() ?? 0
    }

    /// Records an attempt for `exerciseId`.
    public mutating func recordAttempt(_ attempt: AttemptRecord, for exerciseId: String) {
        var current = exerciseProgress[exerciseId] ?? ExerciseProgress(exerciseId: exerciseId)
        current.record(attempt)
        exerciseProgress[exerciseId] = current
    }
}

/// User-configurable application settings.
public struct AppSettings: Codable, Sendable, Hashable {
    public var keyboardRange: KeyboardRange
    public var selectedMidiSourceID: Int32?
    public var synthEnabled: Bool
    public var synthVolume: Float
    public var metronomeClickEnabled: Bool
    public var metronomeVolume: Float
    public var metronomeSubdivision: Int
    public var countInBars: Int
    public var timingCalibrationOffsetMs: Double
    public var strictness: StrictnessPreset
    public var unlockAllLessons: Bool
    public var preferFlats: Bool

    public init(
        keyboardRange: KeyboardRange = .keys49,
        selectedMidiSourceID: Int32? = nil,
        synthEnabled: Bool = true,
        synthVolume: Float = 0.75,
        metronomeClickEnabled: Bool = true,
        metronomeVolume: Float = 0.6,
        metronomeSubdivision: Int = 1,
        countInBars: Int = 1,
        timingCalibrationOffsetMs: Double = 0,
        strictness: StrictnessPreset = .standard,
        unlockAllLessons: Bool = false,
        preferFlats: Bool = false
    ) {
        self.keyboardRange = keyboardRange
        self.selectedMidiSourceID = selectedMidiSourceID
        self.synthEnabled = synthEnabled
        self.synthVolume = synthVolume
        self.metronomeClickEnabled = metronomeClickEnabled
        self.metronomeVolume = metronomeVolume
        self.metronomeSubdivision = metronomeSubdivision
        self.countInBars = countInBars
        self.timingCalibrationOffsetMs = timingCalibrationOffsetMs
        self.strictness = strictness
        self.unlockAllLessons = unlockAllLessons
        self.preferFlats = preferFlats
    }
}

/// Root persisted user progress and settings model.
public struct UserProgress: Codable, Sendable, Hashable {
    public static let currentSchemaVersion: Int = 1

    public var schemaVersion: Int
    public var lessonProgress: [String: LessonProgress]
    public var settings: AppSettings
    public var totalPracticeSeconds: TimeInterval

    public init(
        schemaVersion: Int = UserProgress.currentSchemaVersion,
        lessonProgress: [String: LessonProgress] = [:],
        settings: AppSettings = AppSettings(),
        totalPracticeSeconds: TimeInterval = 0
    ) {
        self.schemaVersion = schemaVersion
        self.lessonProgress = lessonProgress
        self.settings = settings
        self.totalPracticeSeconds = totalPracticeSeconds
    }

    /// Records an attempt for a lesson and exercise, updating total practice time.
    public mutating func recordAttempt(
        _ attempt: AttemptRecord,
        lessonId: String,
        exerciseId: String
    ) {
        var lp = lessonProgress[lessonId] ?? LessonProgress(lessonId: lessonId)
        lp.recordAttempt(attempt, for: exerciseId)
        lessonProgress[lessonId] = lp
        totalPracticeSeconds += max(0, attempt.durationSeconds)
    }

    /// Sets or clears a manual pass override for a lesson.
    public mutating func setManualPass(_ passed: Bool, for lessonId: String) {
        var lp = lessonProgress[lessonId] ?? LessonProgress(lessonId: lessonId)
        lp.manuallyMarkedPassed = passed
        lessonProgress[lessonId] = lp
    }
}
