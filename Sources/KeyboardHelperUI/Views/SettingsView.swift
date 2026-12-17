import KeyboardCore
import SwiftUI

/// Application settings panel for keyboard range, timing calibration offset, strictness preset,
/// count-in bars, notation preferences, unlock override, and progress reset.
public struct SettingsView: View {
    @Bindable var appState: AppState
    @State private var showResetConfirmation = false

    public init(appState: AppState) {
        self.appState = appState
    }

    public var body: some View {
        let settings = appState.userProgress.settings

        Form {
            Section("Piano & Notation") {
                Picker(
                    "Keyboard Range",
                    selection: Binding(
                        get: { settings.keyboardRange },
                        set: { value in appState.updateSettings { $0.keyboardRange = value } }
                    )
                ) {
                    ForEach(KeyboardRange.allCases) { range in
                        Text(range.displayName).tag(range)
                    }
                }

                Toggle(
                    "Prefer Flats (Db, Eb, Gb, Ab, Bb)",
                    isOn: Binding(
                        get: { settings.preferFlats },
                        set: { value in appState.updateSettings { $0.preferFlats = value } }
                    )
                )
            }

            Section("Practice & Timing") {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Timing Calibration Offset")
                        Spacer()
                        Text(String(format: "%+.0f ms", settings.timingCalibrationOffsetMs))
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    Slider(
                        value: Binding(
                            get: { settings.timingCalibrationOffsetMs },
                            set: { value in appState.updateSettings { $0.timingCalibrationOffsetMs = value.rounded() } }
                        ),
                        in: -150...150,
                        step: 1
                    )

                    HStack {
                        Text("+ms = audio plays late / Bluetooth delay")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Reset 0 ms") {
                            appState.updateSettings { $0.timingCalibrationOffsetMs = 0 }
                        }
                        .buttonStyle(.link)
                        .font(.caption)
                        .disabled(settings.timingCalibrationOffsetMs == 0)
                    }
                }
                .padding(.vertical, 4)

                Picker(
                    "Chord Grouping Strictness",
                    selection: Binding(
                        get: { settings.strictness },
                        set: { value in appState.updateSettings { $0.strictness = value } }
                    )
                ) {
                    ForEach(StrictnessPreset.allCases, id: \.self) { preset in
                        Text(preset.displayName).tag(preset)
                    }
                }

                Picker(
                    "Count-In Bars",
                    selection: Binding(
                        get: { settings.countInBars },
                        set: { value in appState.updateSettings { $0.countInBars = value } }
                    )
                ) {
                    Text("0 Bars").tag(0)
                    Text("1 Bar").tag(1)
                    Text("2 Bars").tag(2)
                }
                .pickerStyle(.segmented)
            }

            Section("Curriculum & Progress") {
                Toggle(
                    "Unlock All Lessons",
                    isOn: Binding(
                        get: { settings.unlockAllLessons },
                        set: { value in appState.updateSettings { $0.unlockAllLessons = value } }
                    )
                )

                HStack {
                    Text("Total Practice Time")
                    Spacer()
                    Text(formatDuration(appState.userProgress.totalPracticeSeconds))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                HStack {
                    Text("Storage Location")
                    Spacer()
                    Text(appState.progressStore.fileURL.path)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Button(role: .destructive) {
                    appState.isModalOpen = true
                    showResetConfirmation = true
                } label: {
                    Label("Reset All Progress", systemImage: "trash")
                }
            }
        }
        .formStyle(.grouped)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .alert("Reset All Progress?", isPresented: $showResetConfirmation) {
            Button("Cancel", role: .cancel) {
                appState.isModalOpen = false
            }
            Button("Reset Progress", role: .destructive) {
                appState.resetProgress()
                appState.isModalOpen = false
            }
        } message: {
            Text("This clears all lesson completion badges, exercise scores, and total practice time. Your audio and keyboard settings will be preserved.")
        }
        .onChange(of: showResetConfirmation) { _, presented in
            appState.isModalOpen = presented
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded())
        let mins = total / 60
        let secs = total % 60
        if mins >= 60 {
            let hrs = mins / 60
            let remMins = mins % 60
            return "\(hrs)h \(remMins)m"
        }
        return "\(mins)m \(secs)s"
    }
}
