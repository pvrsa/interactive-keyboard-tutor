import KeyboardCore
import KeyboardHardware
import KeyboardHelperUI
import SwiftUI

@main
struct KeyboardHelperMain: App {
    @NSApplicationDelegateAdaptor(KeyboardHelperAppDelegate.self) private var appDelegate
    @State private var appState = AppState(
        midiInput: MIDIManager(),
        audioEngine: AudioEngine()
    )

    var body: some Scene {
        WindowGroup("KeyboardHelper") {
            KeyboardHelperRootView(appState: appState)
        }
        .defaultSize(width: 1180, height: 760)
    }
}
