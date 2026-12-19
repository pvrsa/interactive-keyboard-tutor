import KeyboardCore
import SwiftUI

/// Lightweight 12-Key Infinite Flashcard Drill for building fast chord, shell voicing,
/// inversion, and Roman numeral recognition with live latency tracking.
public struct FlashcardView: View {
    @Bindable var appState: AppState

    public init(appState: AppState) {
        self.appState = appState
    }

    public var body: some View {
        let engine = appState.flashcardEngine
        let preferFlats = appState.userProgress.settings.preferFlats

        VStack(spacing: 18) {
            filterBar(engine: engine, preferFlats: preferFlats)

            Spacer(minLength: 4)

            if engine.isRunning, let prompt = engine.currentPrompt {
                promptCard(prompt: prompt, engine: engine)
            } else {
                idleCard(engine: engine)
            }

            feedbackStrip(engine: engine)

            statsStrip(engine: engine)

            if !engine.recentAttempts.isEmpty {
                recentStrip(attempts: Array(engine.recentAttempts.prefix(8)))
            }

            Spacer(minLength: 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Filter Bar

    private func filterBar(engine: FlashcardEngine, preferFlats: Bool) -> some View {
        HStack(spacing: 12) {
            Picker("Category", selection: Binding(
                get: { engine.category },
                set: { newValue in
                    engine.category = newValue
                    if engine.isRunning { engine.skipPrompt() }
                }
            )) {
                ForEach(FlashcardCategory.allCases) { category in
                    Text(category.displayName).tag(category)
                }
            }
            .pickerStyle(.menu)
            .fixedSize()

            Picker("Order", selection: Binding(
                get: { engine.order },
                set: { newValue in
                    engine.order = newValue
                    if engine.isRunning { engine.skipPrompt() }
                }
            )) {
                ForEach(FlashcardOrder.allCases) { order in
                    Text(order.displayName).tag(order)
                }
            }
            .pickerStyle(.menu)
            .fixedSize()

            Picker("Key", selection: Binding<PitchClass?>(
                get: { engine.selectedKey },
                set: { newValue in
                    engine.selectedKey = newValue
                    if engine.isRunning { engine.skipPrompt() }
                }
            )) {
                Text("All 12 Keys").tag(Optional<PitchClass>.none)
                Divider()
                ForEach(PitchClass.allCases, id: \.self) { pc in
                    Text(pc.displayName(preferFlats: preferFlats)).tag(Optional(pc))
                }
            }
            .pickerStyle(.menu)
            .fixedSize()

            Toggle("Strict Inv.", isOn: Binding(
                get: { engine.strictInversion || engine.category == .inversions },
                set: { engine.strictInversion = $0 }
            ))
            .toggleStyle(.checkbox)
            .disabled(engine.category == .inversions)
            .help("Require the lowest played note to match the requested bass note")

            Toggle("Hint", isOn: Binding(
                get: { engine.showHint },
                set: { engine.showHint = $0 }
            ))
            .toggleStyle(.checkbox)
            .help("Highlight target keys on the docked keyboard below")

            Spacer()

            Button {
                appState.toggleFreePlayMetronome()
            } label: {
                Label(
                    appState.isFreePlayMetronomeRunning ? "Click On" : "Click",
                    systemImage: appState.isFreePlayMetronomeRunning ? "metronome.fill" : "metronome"
                )
            }
            .buttonStyle(.bordered)
            .help("Toggle optional metronome click at the transport bar BPM")

            if engine.isRunning {
                Button("Skip") {
                    engine.skipPrompt()
                }
                .buttonStyle(.bordered)

                Button {
                    appState.stopFlashcards()
                } label: {
                    Label("Stop", systemImage: "stop.fill")
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
            } else {
                Button {
                    appState.startFlashcards()
                } label: {
                    Label("Start Drill", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.06)))
    }

    // MARK: - Center Cards

    private func idleCard(engine: FlashcardEngine) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "rectangle.on.rectangle.angled")
                .font(.system(size: 38))
                .foregroundStyle(.secondary)
            Text("12-Key Chord Flashcards")
                .font(.title2.weight(.semibold))
            Text("Pick a category and press Start Drill (or Space) to build instant chord, shell voicing, inversion, and Roman numeral recall.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 460)
        }
        .padding(34)
        .frame(maxWidth: 580)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.secondary.opacity(0.06))
        )
    }

    private func promptCard(prompt: FlashcardPrompt, engine: FlashcardEngine) -> some View {
        VStack(spacing: 10) {
            Text(prompt.category.displayName.uppercased())
                .font(.caption.weight(.semibold))
                .tracking(1.2)
                .foregroundStyle(.secondary)

            Text(prompt.displayText)
                .font(.system(size: 68, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.6)
                .lineLimit(1)

            if let subtext = prompt.subtext {
                Text(subtext)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 36)
        .padding(.horizontal, 48)
        .frame(minWidth: 380, maxWidth: 580)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(nsColor: .controlBackgroundColor))
                .shadow(color: .black.opacity(0.08), radius: 10, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.secondary.opacity(0.16), lineWidth: 1)
        )
    }

    // MARK: - Feedback & Stats

    private func feedbackStrip(engine: FlashcardEngine) -> some View {
        Group {
            if let feedback = engine.lastFeedback {
                switch feedback {
                case .correct(let label, let latencyMs):
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Text("\(label) — \(Int(latencyMs.rounded())) ms")
                            .font(.callout.monospacedDigit().weight(.medium))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.green.opacity(0.14)))

                case .wrong(let playedName):
                    HStack(spacing: 6) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.red)
                        Text("Heard: \(playedName)")
                            .font(.callout.weight(.medium))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.red.opacity(0.12)))
                }
            } else {
                Text(" ")
                    .font(.callout)
                    .padding(.vertical, 5)
            }
        }
    }

    private func statsStrip(engine: FlashcardEngine) -> some View {
        HStack(spacing: 24) {
            statBadge(title: "Streak", value: "\(engine.currentStreak)", detail: "Best \(engine.bestStreak)")
            statBadge(title: "Accuracy", value: engine.totalAttempts == 0 ? "—" : "\(Int(engine.accuracyPercent.rounded()))%", detail: "\(engine.correctCount)/\(engine.totalAttempts)")
            statBadge(title: "Median", value: engine.medianLatencyMs.map { "\(Int($0.rounded())) ms" } ?? "—", detail: engine.averageLatencyMs.map { "Avg \(Int($0.rounded())) ms" } ?? "No hits yet")
        }
    }

    private func statBadge(title: String, value: String, detail: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.monospacedDigit().weight(.semibold))
            Text(detail)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.tertiary)
        }
        .frame(minWidth: 92)
    }

    private func recentStrip(attempts: [FlashcardAttempt]) -> some View {
        HStack(spacing: 6) {
            ForEach(attempts) { attempt in
                HStack(spacing: 4) {
                    Text(attempt.prompt.displayText)
                        .font(.caption.weight(.medium))
                    if attempt.correct {
                        Text("\(Int(attempt.latencyMs.rounded()))ms")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "xmark")
                            .font(.caption2)
                            .foregroundStyle(.red)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    Capsule().fill(attempt.correct ? Color.green.opacity(0.12) : Color.red.opacity(0.10))
                )
            }
        }
    }
}
