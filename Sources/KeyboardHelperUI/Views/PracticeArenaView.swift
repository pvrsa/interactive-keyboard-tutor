import KeyboardCore
import SwiftUI

/// Real-time practice arena with Warmup/Exam modes, Speed Ladder, 60fps `TimelineView` + `Canvas`
/// scrolling beat rail (with 2–3 lookahead targets), vector `StaffNotationView`, post-run score card,
/// per-note ms diagnostics, and one-click "Drill Weak Spots".
public struct PracticeArenaView: View {
    @Bindable var appState: AppState
    public let lesson: Lesson

    public init(appState: AppState, lesson: Lesson) {
        self.appState = appState
        self.lesson = lesson
    }

    public var body: some View {
        let sequence = appState.currentSequenceForDisplay
        let engine = appState.practiceEngine
        let preferFlats = appState.userProgress.settings.preferFlats

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                controlHeader(sequence: sequence, engine: engine)

                practiceOptionsRow(baseSequence: appState.currentBaseSequence)

                if lesson.isAttackTimingNotice {
                    attackTimingNoticeBanner
                }

                if appState.customDrillSequence != nil {
                    weakSpotDrillBanner
                }

                if engine.state == .countingIn {
                    countInBanner(engine: engine)
                }

                beatRailSection(sequence: sequence, engine: engine)

                if let staffPrompt = displayedStaffPrompt(sequence: sequence, engine: engine) {
                    staffPreviewCard(prompt: staffPrompt, step: engine.currentStep ?? sequence.steps.first)
                }

                if engine.state == .completed, let result = engine.lastResult {
                    postRunScoreCard(result: result, sequence: sequence, preferFlats: preferFlats)
                }
            }
            .padding(16)
        }
    }

    // MARK: - Controls Header

    private func controlHeader(sequence: DrillSequence, engine: PracticeEngine) -> some View {
        HStack(spacing: 12) {
            Picker("Mode", selection: $appState.practiceMode) {
                ForEach(PracticeMode.allCases, id: \.self) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 165)
            .disabled(appState.isPracticeRunning)

            Toggle("Speed Ladder (+5 BPM)", isOn: $appState.speedLadderEnabled)
                .toggleStyle(.checkbox)
                .disabled(appState.isPracticeRunning)
                .help("Automatically advances +5 BPM per clean rep up to \(sequence.targetBpm) BPM")

            Spacer()

            Text("Target: \(sequence.targetBpm) BPM • Pass ≥ \(Int(lesson.passThreshold))%")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)

            Button {
                appState.toggleExamplePlayback()
            } label: {
                Label(
                    appState.examplePlayer.isPlaying ? "Stop Example" : "Play Example",
                    systemImage: appState.examplePlayer.isPlaying ? "stop.circle" : "ear"
                )
            }
            .buttonStyle(.bordered)

            if appState.isPracticeRunning {
                Button {
                    appState.retryPractice()
                } label: {
                    Label("Retry", systemImage: "arrow.counterclockwise")
                }
                .buttonStyle(.bordered)

                Button {
                    appState.stopPractice()
                } label: {
                    Label("Stop", systemImage: "stop.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            } else {
                Button {
                    appState.startPractice()
                } label: {
                    Label(engine.state == .completed ? "Practice Again" : "Start Practice", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    // MARK: - Hand-Split & Bar-Loop Options (Shown Only When Applicable)

    private func practiceOptionsRow(baseSequence: DrillSequence) -> some View {
        HStack(spacing: 14) {
            if baseSequence.hasTwoHands {
                HStack(spacing: 6) {
                    Text("Hands:")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Picker("Hands", selection: $appState.handPracticeMode) {
                        ForEach(HandPracticeMode.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 260)
                    .disabled(appState.isPracticeRunning)
                }
            }

            if baseSequence.barCount >= 2 {
                HStack(spacing: 6) {
                    Toggle(isOn: $appState.isLoopEnabled) {
                        Label("Loop Bars", systemImage: "repeat")
                            .font(.caption.weight(.medium))
                    }
                    .toggleStyle(.checkbox)
                    .disabled(appState.isPracticeRunning)

                    if appState.isLoopEnabled {
                        Stepper(
                            "From \(appState.loopBarStart)",
                            value: Binding(
                                get: { appState.loopBarStart },
                                set: { newVal in
                                    let clamped = min(max(1, newVal), baseSequence.barCount)
                                    appState.loopBarStart = clamped
                                    if appState.loopBarEnd < clamped {
                                        appState.loopBarEnd = clamped
                                    }
                                }
                            ),
                            in: 1...baseSequence.barCount
                        )
                        .font(.caption.monospacedDigit())
                        .fixedSize()
                        .disabled(appState.isPracticeRunning)

                        Stepper(
                            "To \(appState.loopBarEnd)",
                            value: Binding(
                                get: { appState.loopBarEnd },
                                set: { newVal in
                                    let clamped = min(max(appState.loopBarStart, newVal), baseSequence.barCount)
                                    appState.loopBarEnd = clamped
                                }
                            ),
                            in: appState.loopBarStart...baseSequence.barCount
                        )
                        .font(.caption.monospacedDigit())
                        .fixedSize()
                        .disabled(appState.isPracticeRunning)
                    } else {
                        Text("(1–\(baseSequence.barCount))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.tertiary)
                    }
                }
            }

            Spacer()

            transposeControl
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.06)))
    }

    private var transposeControl: some View {
        HStack(spacing: 6) {
            Text("Transpose:")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

            Menu {
                Button("Original (0 st)") {
                    appState.setTransposeSemitones(0)
                }
                Divider()
                ForEach(-6...6, id: \.self) { offset in
                    if offset != 0 {
                        let sign = offset > 0 ? "+" : ""
                        Button {
                            appState.setTransposeSemitones(offset)
                        } label: {
                            HStack {
                                Text("\(sign)\(offset) st")
                                if offset == appState.transposeSemitones {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                }
            } label: {
                let offset = appState.transposeSemitones
                let labelText = offset == 0 ? "Original" : "\(offset > 0 ? "+" : "")\(offset) st"
                Text(labelText)
                    .font(.caption.monospacedDigit())
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .disabled(appState.isPracticeRunning)

            if appState.transposeSemitones != 0 {
                Button {
                    appState.setTransposeSemitones(0)
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.caption2)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Reset transposition to Original key")
                .disabled(appState.isPracticeRunning)
            }
        }
    }

    // MARK: - Notices & Count-In

    private var attackTimingNoticeBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "waveform.path.ecg")
                .foregroundStyle(.blue)
            Text("Sight-Reading Scoring: Evaluates note attack timing and pitch accuracy; note duration / release is not penalized.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.blue.opacity(0.08)))
    }

    private var weakSpotDrillBanner: some View {
        HStack {
            Label("Weak-Spot Drill Active — Focused on missed or off-pitch steps", systemImage: "scope")
                .font(.caption.weight(.medium))
                .foregroundStyle(.orange)
            Spacer()
            Button("Return to Full Exercise") {
                appState.clearWeakSpotDrill()
            }
            .buttonStyle(.link)
            .font(.caption)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.12)))
    }

    @ViewBuilder
    private func countInBanner(engine: PracticeEngine) -> some View {
        if let clock = appState.activeMetronomeClock {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { _ in
                let snap = clock.beatSnapshot(atHostTime: HostClock.nowHostTime())
                countInView(remaining: max(1, snap.countInRemainingBeats), isBeforeStart: snap.isBeforeStart)
            }
        } else {
            countInView(remaining: engine.currentBeatSnapshot?.countInRemainingBeats ?? 4, isBeforeStart: false)
        }
    }

    private func countInView(remaining: Int, isBeforeStart: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "timer")
                .foregroundStyle(.orange)
            Text(isBeforeStart ? "Get Ready…" : "Count-In: \(remaining)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.orange)
            Text("Play Beat 1 when the playhead crosses 0")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.14)))
    }

    // MARK: - 60fps TimelineView + Canvas Beat Rail

    @ViewBuilder
    private func beatRailSection(sequence: DrillSequence, engine: PracticeEngine) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(sequence.title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if let current = engine.currentStep {
                    Text("Step \(current.index + 1)/\(sequence.steps.count) • \(current.label)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                } else {
                    Text("\(sequence.steps.count) steps • \(Int(sequence.totalBeats)) beats")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }

            let resultsByIndex = Dictionary(uniqueKeysWithValues: engine.stepResults.map { ($0.stepIndex, $0) })

            if let clock = appState.activeMetronomeClock, appState.isPracticeRunning {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { _ in
                    let snap = clock.beatSnapshot(atHostTime: HostClock.nowHostTime())
                    beatRailCanvas(
                        sequence: sequence,
                        drillBeat: snap.drillBeat,
                        currentStepIndex: engine.currentStepIndex,
                        resultsByIndex: resultsByIndex
                    )
                }
                .frame(height: 112)
            } else {
                beatRailCanvas(
                    sequence: sequence,
                    drillBeat: engine.state == .completed ? sequence.totalBeats : 0.0,
                    currentStepIndex: engine.state == .completed ? sequence.steps.count : 0,
                    resultsByIndex: resultsByIndex
                )
                .frame(height: 112)
            }
        }
    }

    private func beatRailCanvas(
        sequence: DrillSequence,
        drillBeat: Double,
        currentStepIndex: Int,
        resultsByIndex: [Int: StepResult]
    ) -> some View {
        Canvas { context, size in
            let playheadX: CGFloat = min(130, size.width * 0.18)
            let availableAhead = max(120, size.width - playheadX - 16)
            let visibleLookaheadBeats: CGFloat = 4.5
            let pixelsPerBeat = availableAhead / visibleLookaheadBeats

            // Background card
            let bgRect = CGRect(origin: .zero, size: size)
            context.fill(Path(roundedRect: bgRect, cornerRadius: 10), with: .color(Color(nsColor: .controlBackgroundColor)))
            context.stroke(Path(roundedRect: bgRect, cornerRadius: 10), with: .color(Color.secondary.opacity(0.2)), lineWidth: 1)

            // Beat grid lines & bar numbers
            let beatsPerBar = max(1, sequence.timeSignature.beatsPerBar)
            let minBeat = Int(floor(drillBeat - 2.0))
            let maxBeat = Int(ceil(drillBeat + Double(visibleLookaheadBeats) + 1.0))

            for beat in minBeat...maxBeat {
                let x = playheadX + CGFloat(Double(beat) - drillBeat) * pixelsPerBeat
                guard x >= 8 && x <= size.width - 8 else { continue }
                let isBarline = (beat >= 0 && beat % beatsPerBar == 0)
                var line = Path()
                line.move(to: CGPoint(x: x, y: 10))
                line.addLine(to: CGPoint(x: x, y: size.height - 10))
                context.stroke(
                    line,
                    with: .color(isBarline ? Color.secondary.opacity(0.45) : Color.secondary.opacity(0.16)),
                    lineWidth: isBarline ? 1.5 : 1.0
                )
            }

            // DrillStep cards (active + 2-3+ lookahead targets)
            for step in sequence.steps {
                let startX = playheadX + CGFloat(step.beatOffset - drillBeat) * pixelsPerBeat
                let width = max(44, CGFloat(step.durationBeats) * pixelsPerBeat - 6)
                let endX = startX + width

                guard endX >= -20 && startX <= size.width + 20 else { continue }

                let cardRect = CGRect(x: startX + 2, y: 20, width: width, height: size.height - 40)
                let result = resultsByIndex[step.index]
                let isCurrent = (step.index == currentStepIndex)
                let lookaheadRank = step.index - currentStepIndex

                let fillColor: Color
                let borderColor: Color
                if let result {
                    fillColor = result.passed ? Color.green.opacity(0.22) : Color.red.opacity(0.20)
                    borderColor = result.passed ? Color.green.opacity(0.7) : Color.red.opacity(0.75)
                } else if isCurrent {
                    fillColor = Color.accentColor.opacity(0.24)
                    borderColor = Color.accentColor
                } else if lookaheadRank >= 1 && lookaheadRank <= 3 {
                    fillColor = Color.orange.opacity(0.12)
                    borderColor = Color.orange.opacity(0.45)
                } else {
                    fillColor = Color.secondary.opacity(0.08)
                    borderColor = Color.secondary.opacity(0.25)
                }

                let cardPath = Path(roundedRect: cardRect, cornerRadius: 8)
                context.fill(cardPath, with: .color(fillColor))
                context.stroke(cardPath, with: .color(borderColor), lineWidth: isCurrent ? 2.0 : 1.0)

                let title = Text(step.label)
                    .font(.system(size: 13, weight: isCurrent ? .bold : .semibold, design: .rounded))
                    .foregroundColor(.primary)
                context.draw(title, at: CGPoint(x: cardRect.midX, y: cardRect.midY - 8))

                if let sub = step.sublabel, cardRect.width >= 56 {
                    let subtitle = Text(sub)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                    context.draw(subtitle, at: CGPoint(x: cardRect.midX, y: cardRect.midY + 11))
                }
            }

            // Playhead line
            var playhead = Path()
            playhead.move(to: CGPoint(x: playheadX, y: 4))
            playhead.addLine(to: CGPoint(x: playheadX, y: size.height - 4))
            context.stroke(playhead, with: .color(Color.accentColor), lineWidth: 2.5)

            let headTriangle = Path { p in
                p.move(to: CGPoint(x: playheadX - 6, y: 4))
                p.addLine(to: CGPoint(x: playheadX + 6, y: 4))
                p.addLine(to: CGPoint(x: playheadX, y: 12))
                p.closeSubpath()
            }
            context.fill(headTriangle, with: .color(Color.accentColor))
        }
    }

    // MARK: - Staff Notation Preview

    private func displayedStaffPrompt(sequence: DrillSequence, engine: PracticeEngine) -> StaffPrompt? {
        if let activePrompt = engine.currentStep?.staffPrompt {
            return activePrompt
        }
        return sequence.steps.first?.staffPrompt
    }

    private func staffPreviewCard(prompt: StaffPrompt, step: DrillStep?) -> some View {
        HStack(spacing: 16) {
            StaffNotationView(prompt: prompt)
                .frame(width: 280, height: prompt.clef == .grand ? 156 : 108)

            VStack(alignment: .leading, spacing: 6) {
                if let step {
                    Text(step.label)
                        .font(.title3.bold())
                    if let sub = step.sublabel {
                        Text(sub)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(prompt.keySignature.label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("Rhythm: \(prompt.rhythmValue.displayName) (\(String(format: "%.1g", prompt.rhythmValue.beats)) beat\(prompt.rhythmValue.beats == 1 ? "" : "s"))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.secondary.opacity(0.18), lineWidth: 1))
    }

    // MARK: - Post-Run Score Card & Per-Note Diagnostics

    private func postRunScoreCard(
        result: SessionScoreResult,
        sequence: DrillSequence,
        preferFlats: Bool
    ) -> some View {
        let hasWeakSpots = result.stepResults.contains(where: { !$0.passed })

        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(result.passed ? "PASSED" : "RETRY")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(result.passed ? Color.green.opacity(0.2) : Color.orange.opacity(0.2)))
                            .foregroundStyle(result.passed ? .green : .orange)

                        Text("\(result.bpm) BPM")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    if !result.passed && result.overallScore >= result.passThreshold && result.bpm < result.targetBpm {
                        Text("Score meets threshold, reach \(result.targetBpm) BPM in Exam mode to pass.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                scoreMetric(title: "Pitch (60%)", value: result.pitchScore)
                scoreMetric(title: "Timing (40%)", value: result.timingScore)
                scoreMetric(title: "Combined", value: result.overallScore, emphasized: true)

                if hasWeakSpots {
                    Button {
                        appState.startWeakSpotDrill()
                    } label: {
                        Label("Drill Weak Spots", systemImage: "scope")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                }
            }

            Divider()

            Text("Per-Note Diagnostics")
                .font(.subheadline.weight(.semibold))

            VStack(spacing: 6) {
                ForEach(result.stepResults) { stepResult in
                    let step = stepResult.stepIndex < sequence.steps.count ? sequence.steps[stepResult.stepIndex] : nil
                    diagnosticRow(stepResult: stepResult, step: step, preferFlats: preferFlats)
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.2), lineWidth: 1))
    }

    private func scoreMetric(title: String, value: Double, emphasized: Bool = false) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(String(format: "%.0f%%", value))
                .font(emphasized ? .title2.bold().monospacedDigit() : .headline.monospacedDigit())
                .foregroundStyle(emphasized ? (value >= lesson.passThreshold ? .green : .orange) : .primary)
        }
    }

    private func diagnosticRow(
        stepResult: StepResult,
        step: DrillStep?,
        preferFlats: Bool
    ) -> some View {
        HStack(spacing: 10) {
            Text("#\(stepResult.stepIndex + 1)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 28, alignment: .leading)

            statusBadge(for: stepResult.rating)
                .frame(width: 84, alignment: .leading)

            Text(step?.label ?? formatNotes(stepResult.expectedNotes, preferFlats: preferFlats))
                .font(.subheadline.weight(.medium))
                .frame(minWidth: 80, alignment: .leading)

            Text("Expected: \(formatNotes(stepResult.expectedNotes, preferFlats: preferFlats, isRest: stepResult.isRest))")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text("Played: \(formatNotes(stepResult.playedNotes, preferFlats: preferFlats, isRest: false))")
                .font(.caption)
                .foregroundStyle(stepResult.pitchMatched ? Color.secondary : Color.red)

            Spacer()

            Text(formatTimingDelta(stepResult))
                .font(.caption.monospacedDigit())
                .foregroundStyle(stepResult.passed ? Color.secondary : Color.red)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(stepResult.passed ? Color.clear : Color.red.opacity(0.06))
        )
    }

    private func statusBadge(for rating: TimingRating) -> some View {
        let (label, color): (String, Color) = {
            switch rating {
            case .perfect: return ("Perfect", .green)
            case .great: return ("Great", .teal)
            case .good: return ("Good", .blue)
            case .poor: return ("Poor", .orange)
            case .wrongPitch: return ("Wrong Pitch", .red)
            case .miss: return ("Missed", .red)
            }
        }()

        return Text(label)
            .font(.caption2.bold())
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Capsule().fill(color.opacity(0.16)))
            .foregroundStyle(color)
    }

    private func formatNotes(_ notes: Set<Int>, preferFlats: Bool, isRest: Bool = false) -> String {
        if isRest && notes.isEmpty {
            return "Rest"
        }
        if notes.isEmpty {
            return "—"
        }
        return notes.sorted().map { SpelledPitch(midiNote: $0, preferFlats: preferFlats).displayName }.joined(separator: " ")
    }

    private func formatTimingDelta(_ stepResult: StepResult) -> String {
        if stepResult.rating == .miss {
            return "Missed"
        }
        guard let delta = stepResult.timingDeltaMs else {
            return stepResult.rating == .wrongPitch ? "Wrong Pitch" : "—"
        }
        let rounded = Int(delta.rounded())
        if rounded == 0 {
            return "0 ms"
        } else if rounded > 0 {
            return "+\(rounded) ms late"
        } else {
            return "\(rounded) ms early"
        }
    }
}
