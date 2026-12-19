import KeyboardCore
import SwiftUI

/// Minimal top transport bar with MIDI device picker, QWERTY toggle, synth/metronome
/// mute & volume, BPM stepper/field, Time Signature, 1x/2x Subdivision, and adaptive Beat LEDs.
public struct TopTransportBar: View {
    @Bindable var appState: AppState
    @State private var bpmDraft: Int

    public init(appState: AppState) {
        self.appState = appState
        self._bpmDraft = State(initialValue: appState.bpm)
    }

    public var body: some View {
        HStack(spacing: 14) {
            midiDeviceControls
            Divider().frame(height: 24)
            qwertyToggleButton
            Divider().frame(height: 24)
            synthControls
            metronomeControls
            Divider().frame(height: 24)
            tempoAndMeterControls
            Spacer(minLength: 8)
            beatLEDCluster
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.bar)
        .overlay(alignment: .bottom) {
            Divider()
        }
        .onChange(of: appState.bpm) { _, newValue in
            if bpmDraft != newValue {
                bpmDraft = newValue
            }
        }
    }

    // MARK: - MIDI Device Picker

    private var midiDeviceControls: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(appState.midiInput.isConnected ? Color.green : Color.secondary.opacity(0.45))
                .frame(width: 8, height: 8)
                .help(appState.midiInput.isConnected ? "MIDI device connected" : "No MIDI device connected")

            Picker(
                "MIDI Input",
                selection: Binding(
                    get: { appState.midiInput.selectedDeviceID },
                    set: { appState.selectMIDIDevice($0) }
                )
            ) {
                Text("All MIDI Inputs").tag(Int32?.none)
                ForEach(appState.midiInput.availableDevices) { device in
                    Text(device.name).tag(Int32?.some(device.id))
                }
            }
            .labelsHidden()
            .frame(minWidth: 135, maxWidth: 185)

            Button {
                appState.refreshMIDIDevices()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.caption)
            }
            .buttonStyle(.borderless)
            .help("Refresh MIDI Devices")
        }
    }

    // MARK: - QWERTY Toggle

    private var qwertyToggleButton: some View {
        Button {
            appState.toggleQwertyMode()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: "keyboard")
                Text(appState.qwertyModeEnabled ? "QWERTY (C\(4 + appState.qwertyOctaveOffset))" : "QWERTY")
                    .font(.caption.weight(.medium))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(appState.qwertyModeEnabled ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(appState.qwertyModeEnabled ? Color.accentColor : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .help("Toggle QWERTY piano keys (A-L white, W-P black, Z/X octave)")
    }

    // MARK: - Synth & Metronome Audio Controls

    private var synthControls: some View {
        HStack(spacing: 5) {
            Button {
                appState.toggleSynthMute()
            } label: {
                Image(systemName: appState.userProgress.settings.synthEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    .foregroundStyle(appState.userProgress.settings.synthEnabled ? Color.primary : Color.secondary)
                    .frame(width: 18)
            }
            .buttonStyle(.borderless)
            .help(appState.userProgress.settings.synthEnabled ? "Mute Synth" : "Unmute Synth")

            Slider(
                value: Binding(
                    get: { Double(appState.userProgress.settings.synthVolume) },
                    set: { appState.setSynthVolume(Float($0)) }
                ),
                in: 0...1
            )
            .frame(width: 62)
            .help("Synth Volume")
        }
    }

    private var metronomeControls: some View {
        HStack(spacing: 5) {
            Button {
                appState.toggleMetronomeMute()
            } label: {
                Image(systemName: appState.userProgress.settings.metronomeClickEnabled ? "metronome.fill" : "metronome")
                    .foregroundStyle(appState.userProgress.settings.metronomeClickEnabled ? Color.accentColor : Color.secondary)
                    .frame(width: 18)
            }
            .buttonStyle(.borderless)
            .help("Toggle Metronome Click (Cmd+M)")

            Slider(
                value: Binding(
                    get: { Double(appState.userProgress.settings.metronomeVolume) },
                    set: { appState.setMetronomeVolume(Float($0)) }
                ),
                in: 0...1
            )
            .frame(width: 62)
            .help("Metronome Click Volume")
        }
    }

    // MARK: - BPM, Time Signature, Subdivision

    private var tempoAndMeterControls: some View {
        HStack(spacing: 8) {
            HStack(spacing: 3) {
                TextField(
                    "BPM",
                    value: $bpmDraft,
                    format: .number
                )
                .textFieldStyle(.roundedBorder)
                .frame(width: 46)
                .multilineTextAlignment(.center)
                .onSubmit {
                    appState.setBpm(bpmDraft)
                    bpmDraft = appState.bpm
                }

                Stepper(
                    "",
                    value: Binding(
                        get: { appState.bpm },
                        set: { appState.setBpm($0) }
                    ),
                    in: 40...220,
                    step: 1
                )
                .labelsHidden()

                Text("BPM")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Picker(
                "Meter",
                selection: Binding(
                    get: { appState.timeSignature },
                    set: { appState.setTimeSignature($0) }
                )
            ) {
                ForEach(TimeSignature.allCases, id: \.self) { sig in
                    Text(sig.label).tag(sig)
                }
            }
            .labelsHidden()
            .frame(width: 66)
            .help("Time Signature")

            Picker(
                "Subdivision",
                selection: Binding(
                    get: { appState.userProgress.settings.metronomeSubdivision },
                    set: { appState.setSubdivision($0) }
                )
            ) {
                Text("1x").tag(1)
                Text("2x").tag(2)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 64)
            .help("Metronome Subdivision (1x Beat / 2x Eighth)")
        }
    }

    // MARK: - Adaptive Beat LEDs

    @ViewBuilder
    private var beatLEDCluster: some View {
        if let clock = appState.activeMetronomeClock {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { _ in
                let snap = clock.beatSnapshot(atHostTime: HostClock.nowHostTime())
                let activeBeat = snap.isBeforeStart ? 0 : snap.beatInBar
                beatLEDs(
                    signature: clock.timeSignature,
                    activeBeat: activeBeat,
                    isCountingIn: snap.isCountingIn
                )
            }
        } else {
            beatLEDs(
                signature: appState.timeSignature,
                activeBeat: 0,
                isCountingIn: false
            )
        }
    }

    private func beatLEDs(
        signature: TimeSignature,
        activeBeat: Int,
        isCountingIn: Bool
    ) -> some View {
        HStack(spacing: 5) {
            ForEach(1...signature.beatsPerBar, id: \.self) { beat in
                let isLit = (beat == activeBeat)
                let isPrimaryAccent = (beat == 1)
                let isSecondaryAccent = (signature.secondaryAccentBeat == beat)

                let baseColor: Color = {
                    if isPrimaryAccent {
                        return isCountingIn ? .yellow : .orange
                    }
                    if isSecondaryAccent {
                        return .teal
                    }
                    return .accentColor
                }()

                Circle()
                    .fill(isLit ? baseColor : baseColor.opacity(0.16))
                    .frame(
                        width: isPrimaryAccent ? 12 : (isSecondaryAccent ? 11 : 9),
                        height: isPrimaryAccent ? 12 : (isSecondaryAccent ? 11 : 9)
                    )
                    .overlay(
                        Circle()
                            .stroke(baseColor.opacity(isPrimaryAccent || isSecondaryAccent ? 0.85 : 0.45), lineWidth: 1)
                    )
                    .shadow(color: isLit ? baseColor.opacity(0.6) : .clear, radius: 4)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.secondary.opacity(0.08))
        )
        .help("Beat Indicator (\(signature.label))")
    }
}
