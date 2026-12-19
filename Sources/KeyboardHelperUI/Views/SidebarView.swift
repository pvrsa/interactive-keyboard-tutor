import KeyboardCore
import SwiftUI

/// Application navigation sidebar featuring Free Play, Settings, and the 7-Module / 40-Lesson
/// curriculum tree with collapsible modules, parallel entry track badges, prerequisite lock states,
/// per-exercise dots, and lesson pass badges.
public struct SidebarView: View {
    @Bindable var appState: AppState
    @State private var expandedModuleIds: Set<String> = Set(CurriculumCatalog.modules.map(\.id))

    public init(appState: AppState) {
        self.appState = appState
    }

    public var body: some View {
        List(
            selection: Binding(
                get: { appState.selectedDestination },
                set: { newValue in
                    if let newValue {
                        appState.selectDestination(newValue)
                    }
                }
            )
        ) {
            Section("Workspace") {
                Label("Free Play", systemImage: "pianokeys")
                    .tag(SidebarDestination.freePlay)

                Label("Flashcards", systemImage: "rectangle.on.rectangle.angled")
                    .tag(SidebarDestination.flashcards)

                Label("Settings", systemImage: "gearshape")
                    .tag(SidebarDestination.settings)
            }

            Section("Curriculum") {
                ForEach(CurriculumCatalog.modules) { module in
                    moduleSection(for: module)
                }
            }
        }
        .listStyle(.sidebar)
        .frame(minWidth: 255)
    }

    @ViewBuilder
    private func moduleSection(for module: Module) -> some View {
        let moduleUnlocked = CurriculumCatalog.isModuleUnlocked(module, progress: appState.userProgress)

        DisclosureGroup(
            isExpanded: Binding(
                get: { expandedModuleIds.contains(module.id) },
                set: { isOpen in
                    if isOpen {
                        expandedModuleIds.insert(module.id)
                    } else {
                        expandedModuleIds.remove(module.id)
                    }
                }
            )
        ) {
            ForEach(module.lessons) { lesson in
                lessonRow(lesson, in: module, moduleUnlocked: moduleUnlocked)
            }
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("M\(module.index)")
                        .font(.caption2.bold())
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            Capsule()
                                .fill(moduleUnlocked ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.15))
                        )
                        .foregroundStyle(moduleUnlocked ? Color.accentColor : Color.secondary)

                    Text(module.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)

                    Spacer(minLength: 4)

                    if module.isEntryTrack {
                        Text("Entry Track")
                            .font(.caption2.weight(.medium))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.green.opacity(0.16)))
                            .foregroundStyle(.green)
                    } else if !moduleUnlocked {
                        Image(systemName: "lock.fill")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                if !moduleUnlocked, let prereqId = module.prerequisiteModuleId,
                   let prereq = CurriculumCatalog.module(id: prereqId) {
                    Text("Unlocks after Module \(prereq.index)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func lessonRow(
        _ lesson: Lesson,
        in module: Module,
        moduleUnlocked: Bool
    ) -> some View {
        let isUnlocked = moduleUnlocked && CurriculumCatalog.isLessonUnlocked(
            lesson,
            in: module,
            progress: appState.userProgress
        )
        let lp = appState.userProgress.lessonProgress[lesson.id]
        let status = lp?.status(for: lesson) ?? .notStarted

        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text("\(lesson.index).")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Text(lesson.title)
                        .font(.subheadline)
                        .lineLimit(1)
                        .foregroundStyle(isUnlocked ? .primary : .secondary)
                }

                HStack(spacing: 4) {
                    ForEach(lesson.exercises) { exercise in
                        let exProgress = lp?.exerciseProgress[exercise.id]
                        exerciseDot(passed: exProgress?.passed == true, attempted: !(exProgress?.attempts.isEmpty ?? true))
                    }
                    if let fastest = lp?.fastestPassedBpm, fastest > 0 {
                        Text("\(fastest) BPM")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .padding(.leading, 4)
                    }
                }
            }

            Spacer(minLength: 4)

            if !isUnlocked {
                Image(systemName: "lock.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if status == .passed {
                HStack(spacing: 3) {
                    if lp?.manuallyMarkedPassed == true {
                        Text("Manual")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Image(systemName: "checkmark.seal.fill")
                        .font(.subheadline)
                        .foregroundStyle(.green)
                }
            } else if status == .inProgress {
                Image(systemName: "circle.lefthalf.filled")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .opacity(isUnlocked ? 1.0 : 0.55)
        .tag(SidebarDestination.lesson(lesson.id))
        .disabled(!isUnlocked)
    }

    @ViewBuilder
    private func exerciseDot(passed: Bool, attempted: Bool) -> some View {
        if passed {
            Circle()
                .fill(Color.green)
                .frame(width: 7, height: 7)
        } else if attempted {
            Circle()
                .fill(Color.orange)
                .frame(width: 7, height: 7)
        } else {
            Circle()
                .stroke(Color.secondary.opacity(0.55), lineWidth: 1)
                .frame(width: 7, height: 7)
        }
    }
}
