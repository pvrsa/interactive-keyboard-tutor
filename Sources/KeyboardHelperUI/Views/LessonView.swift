import KeyboardCore
import SwiftUI

/// Lesson workspace hosting Theory cards with interactive mini-keyboard diagrams,
/// self-enforced MIDI fingering notices, multi-exercise selector tabs, "Play Example",
/// manual completion override, and `PracticeArenaView`.
public struct LessonView: View {
    @Bindable var appState: AppState
    public let lesson: Lesson

    public init(appState: AppState, lesson: Lesson) {
        self.appState = appState
        self.lesson = lesson
    }

    public var body: some View {
        let lp = appState.userProgress.lessonProgress[lesson.id]
        let status = lp?.status(for: lesson) ?? .notStarted
        let isManualPass = lp?.manuallyMarkedPassed == true

        VStack(spacing: 0) {
            lessonHeader(status: status, isManualPass: isManualPass)
            Divider()

            if appState.lessonTab == .theory {
                theoryContent
            } else {
                practiceContent
            }
        }
    }

    // MARK: - Header

    private func lessonHeader(status: LessonStatus, isManualPass: Bool) -> some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    if let module = CurriculumCatalog.module(id: lesson.moduleId) {
                        Text("Module \(module.index) • Lesson \(lesson.index)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    statusBadge(status: status, isManual: isManualPass)
                }

                Text(lesson.title)
                    .font(.title2.bold())

                Text(lesson.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 12)

            Picker("Section", selection: $appState.lessonTab) {
                ForEach(LessonTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 190)

            Button {
                appState.toggleExamplePlayback()
            } label: {
                Label(
                    appState.examplePlayer.isPlaying ? "Stop Example" : "Play Example",
                    systemImage: appState.examplePlayer.isPlaying ? "stop.circle" : "speaker.wave.2"
                )
            }
            .buttonStyle(.bordered)

            Button {
                appState.setManualPass(!isManualPass, for: lesson.id)
            } label: {
                Label(
                    isManualPass ? "Reset Manual Pass" : "Mark Completed",
                    systemImage: isManualPass ? "arrow.uturn.backward" : "checkmark.circle"
                )
            }
            .buttonStyle(.bordered)
            .tint(isManualPass ? .secondary : .green)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.background)
    }

    @ViewBuilder
    private func statusBadge(status: LessonStatus, isManual: Bool) -> some View {
        switch status {
        case .passed:
            Text(isManual ? "Completed (Manual)" : "Passed")
                .font(.caption2.bold())
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.green.opacity(0.18)))
                .foregroundStyle(.green)
        case .inProgress:
            Text("In Progress")
                .font(.caption2.bold())
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.orange.opacity(0.18)))
                .foregroundStyle(.orange)
        case .notStarted:
            Text("Not Started")
                .font(.caption2.weight(.medium))
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.secondary.opacity(0.14)))
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Theory Tab

    private var hasScaleExercise: Bool {
        lesson.moduleId == "module-1" || lesson.exercises.contains {
            $0.kind == .scaleAscendingDescending ||
            $0.kind == .scaleContraryMotion ||
            $0.kind == .scaleHandsTogether
        }
    }

    private var theoryContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if hasScaleExercise {
                    fingeringNoticeBanner
                }

                ForEach(lesson.theorySections) { section in
                    theoryCard(section)
                }

                HStack {
                    Spacer()
                    Button {
                        appState.lessonTab = .practice
                    } label: {
                        Label("Go to Practice", systemImage: "arrow.right.circle.fill")
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.top, 4)
            }
            .padding(18)
        }
    }

    private var fingeringNoticeBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "hand.raised.fingers.spread")
                .font(.title3)
                .foregroundStyle(.indigo)
            VStack(alignment: .leading, spacing: 2) {
                Text("Self-Enforced Scale Fingerings")
                    .font(.subheadline.weight(.semibold))
                Text("Standard MIDI hardware reports note pitch and timing—not which physical finger strikes a key. Follow the 1–5 finger badges on the keyboard for clean thumb crossings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.indigo.opacity(0.09)))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.indigo.opacity(0.25), lineWidth: 1))
    }

    private func theoryCard(_ section: TheorySection) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(section.title)
                .font(.headline)

            Text(section.body)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            if !section.keyTakeaways.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Key Takeaways")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    ForEach(section.keyTakeaways, id: \.self) { item in
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.teal)
                                .padding(.top, 2)
                            Text(item)
                                .font(.callout)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.teal.opacity(0.08)))
            }

            if !section.staffDiagrams.isEmpty {
                staffDiagramStrip(section.staffDiagrams)
            }

            if let tip = section.tip {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb.fill")
                        .foregroundStyle(.yellow)
                    Text(tip)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.10)))
            }

            if let diagram = section.diagram {
                diagramCard(diagram)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.18), lineWidth: 1))
    }

    private func staffDiagramStrip(_ items: [StaffDiagramItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Staff Notation Visual Guide")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.label)
                                .font(.caption.bold())
                                .foregroundStyle(.primary)

                            StaffNotationView(prompt: item.prompt, accentColor: .primary)
                                .frame(width: item.prompt.clef == .grand ? 210 : 165, height: item.prompt.clef == .grand ? 150 : 108)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color(nsColor: .textBackgroundColor)))
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.22), lineWidth: 1))

                            if let caption = item.caption {
                                Text(caption)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(width: item.prompt.clef == .grand ? 210 : 165, alignment: .leading)
                            }
                        }
                    }
                }
            }
        }
    }

    private func diagramCard(_ diagram: KeyboardDiagram) -> some View {
        let range = miniKeyboardRange(for: diagram.highlightedMidiNotes)
        let whiteKeyCount = range.filter { !PitchClass(midiNote: $0).isBlackKey }.count
        let maxKeyWidth: CGFloat = 28
        let idealWidth = CGFloat(max(1, whiteKeyCount)) * maxKeyWidth
        let targetSet = Set(diagram.highlightedMidiNotes)
        let rootSet: Set<Int> = diagram.highlightedMidiNotes.first.map { [$0] } ?? []

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Interactive Diagram")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    if appState.examplePlayer.isPlaying {
                        appState.examplePlayer.stop()
                    } else {
                        appState.playDiagramPreview(diagram)
                    }
                } label: {
                    Label(
                        appState.examplePlayer.isPlaying ? "Stop" : "Hear It",
                        systemImage: appState.examplePlayer.isPlaying ? "stop.fill" : "play.circle"
                    )
                    .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }

            PianoKeyboardView(
                midiRange: range,
                activeNotes: appState.activeMidiNotes.union(appState.examplePlayer.activePreviewNotes),
                targetNotes: targetSet,
                rootNotes: rootSet,
                noteLabels: diagram.labeledNotes,
                preferFlats: appState.userProgress.settings.preferFlats,
                isInteractive: true,
                maxWhiteKeyWidth: maxKeyWidth,
                onNoteOn: { appState.injectVirtualKeyDown($0) },
                onNoteOff: { appState.injectVirtualKeyUp($0) }
            )
            .frame(maxWidth: idealWidth)
            .frame(height: 104)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.25), lineWidth: 1))
        }
    }

    private func miniKeyboardRange(for notes: [Int]) -> ClosedRange<Int> {
        guard let minNote = notes.min(), let maxNote = notes.max() else {
            return 48...72
        }
        let lowOctave = Note.octave(forMidiNote: max(36, minNote - 2))
        let highOctave = Note.octave(forMidiNote: min(84, maxNote + 2))
        let lowC = max(36, Note(pitchClass: .c, octave: lowOctave).midiNumber)
        let highB = min(84, Note(pitchClass: .b, octave: max(lowOctave + 1, highOctave)).midiNumber)
        if highB - lowC < 12 {
            return lowC...min(84, lowC + 24)
        }
        return lowC...highB
    }

    // MARK: - Practice Tab

    private var practiceContent: some View {
        VStack(spacing: 0) {
            if lesson.exercises.count > 1 {
                exerciseSelectorBar
                Divider()
            } else if let instructions = appState.currentExercise.instructions {
                HStack {
                    Label(instructions, systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.secondary.opacity(0.06))
                Divider()
            }

            PracticeArenaView(appState: appState, lesson: lesson)
        }
    }

    private var exerciseSelectorBar: some View {
        let lp = appState.userProgress.lessonProgress[lesson.id]

        return VStack(alignment: .leading, spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(lesson.exercises.enumerated()), id: \.element.id) { index, exercise in
                        let isSelected = (index == appState.selectedExerciseIndex)
                        let passed = lp?.exerciseProgress[exercise.id]?.passed == true

                        Button {
                            appState.selectExercise(at: index)
                        } label: {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(passed ? Color.green : Color.secondary.opacity(0.35))
                                    .frame(width: 8, height: 8)
                                Text(exercise.title)
                                    .font(.caption.weight(isSelected ? .semibold : .regular))
                                Text("(\(exercise.hand.displayName))")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.09))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
            }

            if let instructions = appState.currentExercise.instructions {
                Text(instructions)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
    }
}
