import KeyboardCore
import SwiftUI

/// Live MIDI & QWERTY exploration view showing real-time chord/shell detection,
/// 2-note interval naming, spelled active notes, velocity meter, and sustain pedal state.
public struct FreePlayView: View {
    @Bindable var appState: AppState

    public init(appState: AppState) {
        self.appState = appState
    }

    public var body: some View {
        let preferFlats = appState.userProgress.settings.preferFlats
        let sortedNotes = appState.activeMidiNotes.sorted()

        VStack(spacing: 20) {
            headerBar(preferFlats: preferFlats)

            Spacer(minLength: 10)

            primaryReadout(sortedNotes: sortedNotes, preferFlats: preferFlats)

            activeNotesRow(sortedNotes: sortedNotes, preferFlats: preferFlats)

            telemetryRow

            Spacer(minLength: 10)

            inputHintBanner
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func headerBar(preferFlats: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Free Play")
                    .font(.title2.bold())
                Text("Real-time chord, shell voicing, and interval analyzer")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Menu {
                Button("Off") {
                    appState.freePlayKeyRoot = nil
                }
                Divider()
                Section("Major Keys") {
                    ForEach([PitchClass.c, .g, .d, .a, .e, .f, .aSharp, .dSharp], id: \.self) { root in
                        Button("\(root.displayName(preferFlats: preferFlats)) Major") {
                            appState.freePlayKeyRoot = root
                            appState.freePlayScaleType = .major
                        }
                    }
                }
                Section("Minor Keys") {
                    ForEach([PitchClass.a, .e, .d, .g, .c, .fSharp], id: \.self) { root in
                        Button("\(root.displayName(preferFlats: preferFlats)) Minor") {
                            appState.freePlayKeyRoot = root
                            appState.freePlayScaleType = .naturalMinor
                        }
                    }
                }
            } label: {
                let keyLabel: String = {
                    guard let root = appState.freePlayKeyRoot else { return "Key: Off" }
                    let modeSuffix = appState.freePlayScaleType == .naturalMinor ? "m" : ""
                    return "Key: \(root.displayName(preferFlats: preferFlats))\(modeSuffix)"
                }()
                Label(keyLabel, systemImage: "music.note")
            }
            .controlSize(.small)
            .fixedSize()

            Toggle(
                "Prefer Flats",
                isOn: Binding(
                    get: { preferFlats },
                    set: { value in appState.updateSettings { $0.preferFlats = value } }
                )
            )
            .toggleStyle(.switch)
            .controlSize(.small)

            Button {
                appState.toggleFreePlayMetronome()
            } label: {
                Label(
                    appState.isFreePlayMetronomeRunning ? "Stop Metronome" : "Start Metronome",
                    systemImage: appState.isFreePlayMetronomeRunning ? "stop.fill" : "metronome"
                )
            }
            .buttonStyle(.borderedProminent)
            .tint(appState.isFreePlayMetronomeRunning ? .red : .accentColor)
        }
    }

    @ViewBuilder
    private func primaryReadout(sortedNotes: [Int], preferFlats: Bool) -> some View {
        VStack(spacing: 10) {
            if let detected = appState.detectedChord {
                Text(detected.symbol.displayName(preferFlats: preferFlats))
                    .font(.system(size: 62, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                HStack(spacing: 8) {
                    Text(detected.symbol.quality.displayName)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)

                    if let roman = appState.detectedRomanNumeral {
                        Text(roman)
                            .font(.subheadline.bold().monospacedDigit())
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.teal.opacity(0.18)))
                            .foregroundStyle(.teal)
                    }

                    if detected.isShellVoicing {
                        Text("Shell Voicing (3-7)")
                            .font(.caption.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(Color.purple.opacity(0.18)))
                            .foregroundStyle(.purple)
                    }
                }
            } else if let interval = appState.detectedInterval, sortedNotes.count == 2 {
                Text(interval)
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                let low = SpelledPitch(midiNote: sortedNotes[0], preferFlats: preferFlats).displayName
                let high = SpelledPitch(midiNote: sortedNotes[1], preferFlats: preferFlats).displayName
                Text("\(low) → \(high) (\(sortedNotes[1] - sortedNotes[0]) semitones)")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            } else if sortedNotes.count == 1, let single = sortedNotes.first {
                let spelled = SpelledPitch(midiNote: single, preferFlats: preferFlats)
                let note = Note(midiNumber: single)
                Text(spelled.displayName)
                    .font(.system(size: 58, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text(String(format: "MIDI %d • %.1f Hz", single, note.frequencyHz))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            } else if !sortedNotes.isEmpty {
                Text("\(sortedNotes.count) Notes Held")
                    .font(.system(size: 38, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                Text("Play a recognized triad, 7th chord, or shell voicing")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Play Any Notes")
                    .font(.system(size: 40, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary.opacity(0.75))
                Text("Connect a MIDI keyboard, enable QWERTY mode, or click keys below")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
        )
    }

    private func activeNotesRow(sortedNotes: [Int], preferFlats: Bool) -> some View {
        HStack(spacing: 8) {
            Text("Active Notes:")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            if sortedNotes.isEmpty {
                Text("None")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            } else {
                ForEach(sortedNotes, id: \.self) { midi in
                    let spelled = SpelledPitch(midiNote: midi, preferFlats: preferFlats)
                    Text(spelled.displayName)
                        .font(.subheadline.bold().monospacedDigit())
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.accentColor.opacity(0.16)))
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
        .frame(minHeight: 28)
    }

    private var telemetryRow: some View {
        HStack(spacing: 20) {
            HStack(spacing: 10) {
                Text("Velocity")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                GeometryReader { proxy in
                    let fraction = Double(appState.lastVelocity) / 127.0
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.secondary.opacity(0.16))
                        Capsule()
                            .fill(velocityColor(for: appState.lastVelocity))
                            .frame(width: max(0, proxy.size.width * fraction))
                    }
                }
                .frame(width: 160, height: 10)

                Text("\(appState.lastVelocity)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 28, alignment: .trailing)
            }

            HStack(spacing: 6) {
                Circle()
                    .fill(appState.sustainPedalDown ? Color.green : Color.secondary.opacity(0.35))
                    .frame(width: 8, height: 8)
                Text(appState.sustainPedalDown ? "Sustain Pedal (CC64): ON" : "Sustain Pedal (CC64): OFF")
                    .font(.caption.weight(.medium))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(appState.sustainPedalDown ? Color.green.opacity(0.15) : Color.secondary.opacity(0.1))
            )
        }
    }

    private var inputHintBanner: some View {
        HStack(spacing: 12) {
            if appState.qwertyModeEnabled {
                Label(
                    "QWERTY Active — White: A S D F G H J K L • Black: W E T Y U O P • Octave: Z / X",
                    systemImage: "keyboard"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            } else {
                Label(
                    "Shortcuts: Space toggles metronome • Cmd+M toggles click • Toggle QWERTY in top bar",
                    systemImage: "info.circle"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    private func velocityColor(for velocity: UInt8) -> Color {
        if velocity >= 100 { return .orange }
        if velocity >= 55 { return .green }
        return .accentColor
    }
}
