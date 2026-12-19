import KeyboardCore
import SwiftUI

/// Interactive `Canvas`-rendered piano keyboard honoring `KeyboardRange` (`25/32/49/61/88`)
/// or an explicit MIDI note range, supporting pressed keys, target notes, root indicators,
/// finger/note labels, and glissando-safe mouse click/release input.
public struct PianoKeyboardView: View {
    public let midiRange: ClosedRange<Int>
    public let activeNotes: Set<Int>
    public let targetNotes: Set<Int>
    public let autoNotes: Set<Int>
    public let scaleNotes: Set<Int>
    public let rootNotes: Set<Int>
    public let noteLabels: [Int: String]
    public let preferFlats: Bool
    public let isInteractive: Bool
    public let maxWhiteKeyWidth: CGFloat?
    public let onNoteOn: ((Int) -> Void)?
    public let onNoteOff: ((Int) -> Void)?

    @State private var activeMouseNote: Int?

    public init(
        range: KeyboardRange = .defaultRange,
        activeNotes: Set<Int> = [],
        targetNotes: Set<Int> = [],
        autoNotes: Set<Int> = [],
        scaleNotes: Set<Int> = [],
        rootNotes: Set<Int> = [],
        fingerHints: [Int: Int] = [:],
        noteLabels: [Int: String] = [:],
        preferFlats: Bool = false,
        isInteractive: Bool = true,
        maxWhiteKeyWidth: CGFloat? = 40,
        onNoteOn: ((Int) -> Void)? = nil,
        onNoteOff: ((Int) -> Void)? = nil
    ) {
        self.midiRange = range.midiRange
        self.activeNotes = activeNotes
        self.targetNotes = targetNotes
        self.autoNotes = autoNotes
        self.scaleNotes = scaleNotes
        self.rootNotes = rootNotes
        var merged = noteLabels
        for (midi, finger) in fingerHints where merged[midi] == nil {
            merged[midi] = "\(finger)"
        }
        self.noteLabels = merged
        self.preferFlats = preferFlats
        self.isInteractive = isInteractive
        self.maxWhiteKeyWidth = maxWhiteKeyWidth
        self.onNoteOn = onNoteOn
        self.onNoteOff = onNoteOff
    }

    public init(
        midiRange: ClosedRange<Int>,
        activeNotes: Set<Int> = [],
        targetNotes: Set<Int> = [],
        autoNotes: Set<Int> = [],
        scaleNotes: Set<Int> = [],
        rootNotes: Set<Int> = [],
        noteLabels: [Int: String] = [:],
        preferFlats: Bool = false,
        isInteractive: Bool = true,
        maxWhiteKeyWidth: CGFloat? = 40,
        onNoteOn: ((Int) -> Void)? = nil,
        onNoteOff: ((Int) -> Void)? = nil
    ) {
        self.midiRange = midiRange
        self.activeNotes = activeNotes
        self.targetNotes = targetNotes
        self.autoNotes = autoNotes
        self.scaleNotes = scaleNotes
        self.rootNotes = rootNotes
        self.noteLabels = noteLabels
        self.preferFlats = preferFlats
        self.isInteractive = isInteractive
        self.maxWhiteKeyWidth = maxWhiteKeyWidth
        self.onNoteOn = onNoteOn
        self.onNoteOff = onNoteOff
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = PianoLayout(
                size: proxy.size,
                midiRange: midiRange,
                maxWhiteKeyWidth: maxWhiteKeyWidth
            )

            Canvas { context, size in
                drawWhiteKeys(context: &context, layout: layout, size: size)
                drawBlackKeys(context: &context, layout: layout)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard isInteractive else { return }
                        let hitNote = layout.hitTest(point: value.location)
                        if hitNote != activeMouseNote {
                            if let previous = activeMouseNote {
                                onNoteOff?(previous)
                            }
                            activeMouseNote = hitNote
                            if let hitNote {
                                onNoteOn?(hitNote)
                            }
                        }
                    }
                    .onEnded { _ in
                        if let previous = activeMouseNote {
                            onNoteOff?(previous)
                            activeMouseNote = nil
                        }
                    }
            )
            .onDisappear {
                if let previous = activeMouseNote {
                    onNoteOff?(previous)
                    activeMouseNote = nil
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Drawing

    private func drawWhiteKeys(context: inout GraphicsContext, layout: PianoLayout, size: CGSize) {
        let cornerRadius = max(2, min(5, layout.whiteKeyWidth * 0.14))

        for key in layout.whiteKeys {
            let isPressed = activeNotes.contains(key.midi)
            let isTarget = targetNotes.contains(key.midi)
            let isAuto = autoNotes.contains(key.midi)
            let isInScale = scaleNotes.contains(key.midi)
            let isRoot = rootNotes.contains(key.midi)

            let fillColor: Color
            if isPressed && isTarget {
                fillColor = Color.green.opacity(0.62)
            } else if isPressed {
                fillColor = Color.accentColor.opacity(0.55)
            } else if isTarget {
                fillColor = Color.orange.opacity(0.32)
            } else if isAuto {
                fillColor = Color.cyan.opacity(0.24)
            } else if isInScale {
                fillColor = Color.teal.opacity(0.14)
            } else {
                fillColor = Color(white: 0.98)
            }

            let keyRect = key.rect.insetBy(dx: 0.5, dy: 0)
            let path = Path(roundedRect: keyRect, cornerRadius: cornerRadius)
            context.fill(path, with: .color(fillColor))
            context.stroke(
                path,
                with: .color(isTarget ? Color.orange.opacity(0.85) : Color.black.opacity(0.28)),
                lineWidth: isTarget ? 1.5 : 0.8
            )

            // Root indicator dot near bottom
            if isRoot {
                let dotSize = max(5, min(9, layout.whiteKeyWidth * 0.25))
                let dotRect = CGRect(
                    x: keyRect.midX - dotSize / 2,
                    y: keyRect.maxY - dotSize - 20,
                    width: dotSize,
                    height: dotSize
                )
                context.fill(Path(ellipseIn: dotRect), with: .color(Color.purple))
            }

            // Finger / custom hint badge
            if let label = noteLabels[key.midi] {
                let badgeSize = max(14, min(22, layout.whiteKeyWidth * 0.62))
                let badgeRect = CGRect(
                    x: keyRect.midX - badgeSize / 2,
                    y: keyRect.maxY - badgeSize - 18,
                    width: badgeSize,
                    height: badgeSize
                )
                context.fill(Path(ellipseIn: badgeRect), with: .color(Color.indigo))
                let text = Text(label)
                    .font(.system(size: max(9, badgeSize * 0.55), weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                context.draw(text, at: CGPoint(x: badgeRect.midX, y: badgeRect.midY))
            }

            // Octave C label or active pitch label at bottom
            let note = Note(midiNumber: key.midi)
            if note.pitchClass == .c || isPressed || isTarget {
                let fontSize = max(8, min(11, layout.whiteKeyWidth * 0.34))
                let caption = note.pitchClass == .c
                    ? "C\(note.octave)"
                    : note.pitchClass.displayName(preferFlats: preferFlats)
                let labelText = Text(caption)
                    .font(.system(size: fontSize, weight: note.pitchClass == .c ? .semibold : .medium, design: .rounded))
                    .foregroundColor(isPressed ? .primary : .secondary)
                context.draw(labelText, at: CGPoint(x: keyRect.midX, y: size.height - 9))
            }
        }
    }

    private func drawBlackKeys(context: inout GraphicsContext, layout: PianoLayout) {
        let cornerRadius = max(2, min(4, layout.blackKeyWidth * 0.18))

        for key in layout.blackKeys {
            let isPressed = activeNotes.contains(key.midi)
            let isTarget = targetNotes.contains(key.midi)
            let isAuto = autoNotes.contains(key.midi)
            let isInScale = scaleNotes.contains(key.midi)
            let isRoot = rootNotes.contains(key.midi)

            let fillColor: Color
            if isPressed && isTarget {
                fillColor = Color.green
            } else if isPressed {
                fillColor = Color.accentColor
            } else if isTarget {
                fillColor = Color.orange
            } else if isAuto {
                fillColor = Color.cyan.opacity(0.82)
            } else if isInScale {
                fillColor = Color.teal.opacity(0.58)
            } else {
                fillColor = Color(white: 0.14)
            }

            let path = Path(roundedRect: key.rect, cornerRadius: cornerRadius)
            context.fill(path, with: .color(fillColor))
            context.stroke(
                path,
                with: .color(isTarget ? Color.yellow.opacity(0.9) : Color.black.opacity(0.75)),
                lineWidth: isTarget ? 1.4 : 0.8
            )

            if isRoot {
                let dotSize = max(4, min(7, layout.blackKeyWidth * 0.32))
                let dotRect = CGRect(
                    x: key.rect.midX - dotSize / 2,
                    y: key.rect.maxY - dotSize - 6,
                    width: dotSize,
                    height: dotSize
                )
                context.fill(Path(ellipseIn: dotRect), with: .color(Color.purple.opacity(0.95)))
            }

            if let label = noteLabels[key.midi] {
                let badgeSize = max(12, min(18, layout.blackKeyWidth * 0.82))
                let badgeRect = CGRect(
                    x: key.rect.midX - badgeSize / 2,
                    y: key.rect.maxY - badgeSize - 6,
                    width: badgeSize,
                    height: badgeSize
                )
                context.fill(Path(ellipseIn: badgeRect), with: .color(Color.indigo))
                let text = Text(label)
                    .font(.system(size: max(8, badgeSize * 0.56), weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                context.draw(text, at: CGPoint(x: badgeRect.midX, y: badgeRect.midY))
            }
        }
    }
}

// MARK: - Shared Geometry Layout

private struct PianoKeyGeometry {
    let midi: Int
    let rect: CGRect
}

private struct PianoLayout {
    let whiteKeys: [PianoKeyGeometry]
    let blackKeys: [PianoKeyGeometry]
    let whiteKeyWidth: CGFloat
    let blackKeyWidth: CGFloat

    init(size: CGSize, midiRange: ClosedRange<Int>, maxWhiteKeyWidth: CGFloat? = nil) {
        var whiteMidis: [Int] = []
        for midi in midiRange where !PitchClass(midiNote: midi).isBlackKey {
            whiteMidis.append(midi)
        }

        let whiteCount = max(1, whiteMidis.count)
        let rawWidth = size.width / CGFloat(whiteCount)
        let wWidth = maxWhiteKeyWidth.map { min(rawWidth, $0) } ?? rawWidth
        let totalWidth = wWidth * CGFloat(whiteCount)
        let originX = max(0, (size.width - totalWidth) / 2.0)
        let bWidth = wWidth * 0.62
        let bHeight = size.height * 0.60

        self.whiteKeyWidth = wWidth
        self.blackKeyWidth = bWidth

        var whites: [PianoKeyGeometry] = []
        whites.reserveCapacity(whiteCount)
        var whiteIndexByMidi: [Int: Int] = [:]

        for (index, midi) in whiteMidis.enumerated() {
            whiteIndexByMidi[midi] = index
            let rect = CGRect(
                x: originX + CGFloat(index) * wWidth,
                y: 0,
                width: wWidth,
                height: size.height
            )
            whites.append(PianoKeyGeometry(midi: midi, rect: rect))
        }

        var blacks: [PianoKeyGeometry] = []
        for midi in midiRange where PitchClass(midiNote: midi).isBlackKey {
            let leftWhiteIndex: Int
            if let prevIdx = whiteIndexByMidi[midi - 1] {
                leftWhiteIndex = prevIdx
            } else if let nextIdx = whiteIndexByMidi[midi + 1] {
                leftWhiteIndex = nextIdx - 1
            } else {
                continue
            }
            let x = originX + CGFloat(leftWhiteIndex + 1) * wWidth - (bWidth / 2.0)
            let rect = CGRect(x: x, y: 0, width: bWidth, height: bHeight)
            blacks.append(PianoKeyGeometry(midi: midi, rect: rect))
        }

        self.whiteKeys = whites
        self.blackKeys = blacks
    }

    func hitTest(point: CGPoint) -> Int? {
        if let black = blackKeys.first(where: { $0.rect.contains(point) }) {
            return black.midi
        }
        if let white = whiteKeys.first(where: { $0.rect.contains(point) }) {
            return white.midi
        }
        return nil
    }
}
