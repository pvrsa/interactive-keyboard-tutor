import AppKit
import KeyboardCore
import SwiftUI

/// macOS `NSApplicationDelegate` configuring regular foreground activation and stuck-note cleanup.
@MainActor
public final class KeyboardHelperAppDelegate: NSObject, NSApplicationDelegate {
    public var onResignActive: (@MainActor () -> Void)?

    public override init() {
        super.init()
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.async {
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }
    }

    public func applicationDidResignActive(_ notification: Notification) {
        onResignActive?()
    }

    public func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

/// Root workspace view combining `TopTransportBar`, `NavigationSplitView` (`SidebarView` + detail),
/// docked `PianoKeyboardView`, collision-free shortcuts, and QWERTY key monitoring.
public struct KeyboardHelperRootView: View {
    @Bindable var appState: AppState
    @State private var keyMonitor: KeyEventMonitor?

    public init(appState: AppState) {
        self.appState = appState
    }

    public var body: some View {
        VStack(spacing: 0) {
            TopTransportBar(appState: appState)

            NavigationSplitView {
                SidebarView(appState: appState)
            } detail: {
                detailContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationSplitViewStyle(.balanced)

            Divider()

            dockedKeyboard
        }
        .frame(minWidth: 1020, minHeight: 660)
        .background(shortcutCommandsLayer)
        .onAppear {
            if let delegate = NSApp.delegate as? KeyboardHelperAppDelegate {
                let state = appState
                delegate.onResignActive = { [weak state] in
                    state?.handleAppDidResignActive()
                }
            }
            if keyMonitor == nil {
                keyMonitor = KeyEventMonitor(appState: appState)
            }
        }
        .onDisappear {
            keyMonitor?.stop()
            keyMonitor = nil
        }
    }

    @ViewBuilder
    private var detailContent: some View {
        switch appState.selectedDestination {
        case .freePlay:
            FreePlayView(appState: appState)
        case .flashcards:
            FlashcardView(appState: appState)
        case .settings:
            SettingsView(appState: appState)
        case .lesson(let lessonId):
            let lesson = CurriculumCatalog.lesson(id: lessonId) ?? appState.currentLesson
            LessonView(appState: appState, lesson: lesson)
        }
    }

    private var dockedKeyboard: some View {
        let settings = appState.userProgress.settings
        let isLessonPractice: Bool = {
            if case .lesson = appState.selectedDestination {
                return appState.lessonTab == .practice || appState.isPracticeRunning
            }
            return false
        }()

        let activeStep = appState.practiceEngine.currentStep
            ?? (isLessonPractice ? appState.currentSequenceForDisplay.steps.first : nil)

        let split: (player: Set<Int>, auto: Set<Int>) = {
            guard isLessonPractice, let step = activeStep else { return ([], []) }
            let mode = appState.isPracticeRunning ? appState.practiceEngine.handPracticeMode : appState.handPracticeMode
            return step.splitNotes(for: mode)
        }()
        let targetNotes: Set<Int> = {
            if appState.selectedDestination == .flashcards,
               appState.flashcardEngine.isRunning,
               appState.flashcardEngine.showHint,
               let prompt = appState.flashcardEngine.currentPrompt {
                return prompt.targetMidiNotes
            }
            return split.player
        }()
        let autoNotes = split.auto
        let scaleNotes = appState.inKeyHighlightNotes
        let fingerHints: [Int: Int] = isLessonPractice ? (activeStep?.fingeringHint ?? [:]) : [:]
        let rootNotes: Set<Int> = {
            if isLessonPractice, targetNotes.count >= 3, let lowest = targetNotes.min() {
                return [lowest]
            }
            return []
        }()

        return PianoKeyboardView(
            range: settings.keyboardRange,
            activeNotes: appState.activeMidiNotes.union(appState.examplePlayer.activePreviewNotes),
            targetNotes: targetNotes,
            autoNotes: autoNotes,
            scaleNotes: scaleNotes,
            rootNotes: rootNotes,
            fingerHints: fingerHints,
            preferFlats: settings.preferFlats,
            isInteractive: true,
            onNoteOn: { appState.injectVirtualKeyDown($0) },
            onNoteOff: { appState.injectVirtualKeyUp($0) }
        )
        .frame(height: 138)
    }

    private var shortcutCommandsLayer: some View {
        Group {
            Button("") {
                handleCmdReturn()
            }
            .keyboardShortcut(.return, modifiers: .command)

            Button("") {
                handleCmdR()
            }
            .keyboardShortcut("r", modifiers: .command)

            Button("") {
                appState.toggleExamplePlayback()
            }
            .keyboardShortcut("e", modifiers: .command)

            Button("") {
                appState.toggleMetronomeMute()
            }
            .keyboardShortcut("m", modifiers: .command)
        }
        .labelsHidden()
        .opacity(0)
        .frame(width: 0, height: 0)
        .allowsHitTesting(false)
    }

    private func handleCmdReturn() {
        guard !appState.isSettingsActive, !appState.isModalOpen else { return }
        switch appState.selectedDestination {
        case .lesson:
            appState.lessonTab = .practice
            if appState.isPracticeRunning {
                appState.stopPractice()
            } else {
                appState.startPractice()
            }
        case .freePlay:
            appState.toggleFreePlayMetronome()
        case .flashcards:
            appState.toggleFlashcards()
        case .settings:
            break
        }
    }

    private func handleCmdR() {
        guard !appState.isSettingsActive, !appState.isModalOpen else { return }
        if case .lesson = appState.selectedDestination {
            appState.lessonTab = .practice
            appState.retryPractice()
        }
    }
}

// MARK: - NSEvent Local Monitor for QWERTY & Scoped Bare Space

@MainActor
private final class KeyEventMonitor {
    private let box = MonitorBox()
    private weak var appState: AppState?

    init(appState: AppState) {
        self.appState = appState
        let token = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp]) { [weak self] event in
            guard let self else { return event }
            return self.handle(event)
        }
        box.setToken(token)
    }

    func stop() {
        box.clear()
    }

    private func handle(_ event: NSEvent) -> NSEvent? {
        guard let appState else { return event }

        // Never intercept while typing inside a text field/editor or when modifiers are held.
        if let responder = NSApp.keyWindow?.firstResponder, responder is NSTextView {
            return event
        }
        let disallowedModifiers: NSEvent.ModifierFlags = [.command, .control, .option]
        if !event.modifierFlags.intersection(disallowedModifiers).isEmpty {
            return event
        }

        // Bare Spacebar scoped strictly to Practice / FreePlay when QWERTY is OFF & modals/Settings closed.
        if event.keyCode == 49 { // Spacebar
            guard appState.canUseBareSpaceShortcut else { return event }
            if event.type == .keyDown && !event.isARepeat {
                switch appState.selectedDestination {
                case .freePlay:
                    appState.toggleFreePlayMetronome()
                    return nil
                case .flashcards:
                    appState.toggleFlashcards()
                    return nil
                case .lesson where appState.lessonTab == .practice:
                    if appState.isPracticeRunning {
                        appState.stopPractice()
                    } else {
                        appState.startPractice()
                    }
                    return nil
                default:
                    return event
                }
            } else if event.type == .keyUp {
                switch appState.selectedDestination {
                case .freePlay:
                    return nil
                case .flashcards:
                    return nil
                case .lesson where appState.lessonTab == .practice:
                    return nil
                default:
                    return event
                }
            }
            return event
        }

        // QWERTY piano keys when QWERTY mode is ON.
        guard appState.qwertyModeEnabled,
              let chars = event.charactersIgnoringModifiers,
              chars.count == 1 else {
            return event
        }

        if event.type == .keyDown {
            if appState.handleQwertyKeyDown(chars, isRepeat: event.isARepeat) {
                return nil
            }
        } else if event.type == .keyUp {
            if appState.handleQwertyKeyUp(chars) {
                return nil
            }
        }

        return event
    }
}

private final class MonitorBox: @unchecked Sendable {
    private var token: Any?

    func setToken(_ token: Any?) {
        self.token = token
    }

    func clear() {
        if let token {
            NSEvent.removeMonitor(token)
            self.token = nil
        }
    }

    deinit {
        clear()
    }
}
