import KeyboardCore
import SwiftUI

/// Custom vector `Path` music notation renderer (no Unicode music glyphs).
/// Supports Treble, Bass, and Grand Staff (with curly brace + connecting barline),
/// key signatures, rhythm noteheads/stems/flags, rests, ledger lines, and accidentals.
public struct StaffNotationView: View {
    public let prompt: StaffPrompt
    public var accentColor: Color = .primary

    public init(prompt: StaffPrompt, accentColor: Color = .primary) {
        self.prompt = prompt
        self.accentColor = accentColor
    }

    public var body: some View {
        Canvas { context, size in
            let renderer = StaffVectorRenderer(size: size, prompt: prompt, accentColor: accentColor)
            renderer.draw(in: &context)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
    }

    private var accessibilityDescription: String {
        if prompt.isRest {
            return "\(prompt.rhythmValue.displayName) rest on \(prompt.clef.rawValue) staff"
        }
        let all = (prompt.bassPitches + prompt.treblePitches).map(\.displayName).joined(separator: ", ")
        return "\(prompt.clef.rawValue) staff: \(all)"
    }
}

// MARK: - Vector Staff Renderer

private struct StaffVectorRenderer {
    let size: CGSize
    let prompt: StaffPrompt
    let accentColor: Color

    // Reference diatonic numbers (C4 = 28)
    private static let trebleBottomDiatonic = 30 // E4
    private static let trebleMiddleDiatonic = 34 // B4
    private static let trebleTopDiatonic = 38    // F5

    private static let bassBottomDiatonic = 18   // G2
    private static let bassMiddleDiatonic = 22   // D3
    private static let bassTopDiatonic = 26      // A3

    func draw(in context: inout GraphicsContext) {
        let isGrand = prompt.clef == .grand
        let paddingX: CGFloat = isGrand ? 22 : 14
        let staffLeft = paddingX
        let staffRight = max(staffLeft + 60, size.width - 14)

        let stepHeight: CGFloat
        if isGrand {
            // Total vertical span needed: ~22 diatonic steps comfortably
            stepHeight = min(max(size.height / 28.0, 3.2), 6.2)
        } else {
            stepHeight = min(max(size.height / 16.0, 4.0), 7.5)
        }
        let lineSpacing = stepHeight * 2.0

        let trebleBottomY: CGFloat
        let bassBottomY: CGFloat

        if isGrand {
            let centerY = size.height * 0.5
            let gapHalf = lineSpacing * 2.6
            trebleBottomY = centerY - gapHalf
            bassBottomY = centerY + gapHalf + lineSpacing * 4.0
        } else {
            let centerY = size.height * 0.5
            let staffHeight = lineSpacing * 4.0
            trebleBottomY = centerY + staffHeight * 0.5
            bassBottomY = centerY + staffHeight * 0.5
        }

        let keySigCount = abs(min(max(prompt.keySignature.accidentals, -7), 7))
        let clefWidth: CGFloat = stepHeight * 5.2
        let keySigSpacing: CGFloat = stepHeight * 2.1
        let keySigStartX = staffLeft + stepHeight * 1.4 + clefWidth
        let noteCenterX = max(
            keySigStartX + CGFloat(keySigCount) * keySigSpacing + stepHeight * 6.0,
            (staffLeft + staffRight) * 0.58
        )

        if isGrand {
            let topLineY = trebleBottomY - lineSpacing * 4.0
            let bottomLineY = bassBottomY
            drawConnectingBarline(in: &context, x: staffLeft, topY: topLineY, bottomY: bottomLineY)
            drawGrandBrace(in: &context, x: staffLeft - stepHeight * 0.6, topY: topLineY, bottomY: bottomLineY, step: stepHeight)

            drawFiveLines(in: &context, left: staffLeft, right: staffRight, bottomY: trebleBottomY, lineSpacing: lineSpacing)
            drawFiveLines(in: &context, left: staffLeft, right: staffRight, bottomY: bassBottomY, lineSpacing: lineSpacing)

            drawTrebleClef(in: &context, x: staffLeft + stepHeight * 3.0, bottomY: trebleBottomY, step: stepHeight)
            drawBassClef(in: &context, x: staffLeft + stepHeight * 2.6, bottomY: bassBottomY, step: stepHeight)

            drawKeySignature(in: &context, clef: .treble, startX: keySigStartX, spacing: keySigSpacing, bottomY: trebleBottomY, step: stepHeight)
            drawKeySignature(in: &context, clef: .bass, startX: keySigStartX, spacing: keySigSpacing, bottomY: bassBottomY, step: stepHeight)

            if prompt.isRest {
                drawRest(in: &context, rhythm: prompt.rhythmValue, centerX: noteCenterX, bottomY: trebleBottomY, step: stepHeight)
                drawRest(in: &context, rhythm: prompt.rhythmValue, centerX: noteCenterX, bottomY: bassBottomY, step: stepHeight)
            } else {
                drawPitches(prompt.treblePitches, clef: .treble, in: &context, centerX: noteCenterX, bottomY: trebleBottomY, step: stepHeight)
                drawPitches(prompt.bassPitches, clef: .bass, in: &context, centerX: noteCenterX, bottomY: bassBottomY, step: stepHeight)
            }
        } else if prompt.clef == .bass {
            drawFiveLines(in: &context, left: staffLeft, right: staffRight, bottomY: bassBottomY, lineSpacing: lineSpacing)
            drawBassClef(in: &context, x: staffLeft + stepHeight * 2.6, bottomY: bassBottomY, step: stepHeight)
            drawKeySignature(in: &context, clef: .bass, startX: keySigStartX, spacing: keySigSpacing, bottomY: bassBottomY, step: stepHeight)

            if prompt.isRest {
                drawRest(in: &context, rhythm: prompt.rhythmValue, centerX: noteCenterX, bottomY: bassBottomY, step: stepHeight)
            } else {
                let pitches = prompt.bassPitches.isEmpty ? prompt.treblePitches : prompt.bassPitches
                drawPitches(pitches, clef: .bass, in: &context, centerX: noteCenterX, bottomY: bassBottomY, step: stepHeight)
            }
        } else {
            drawFiveLines(in: &context, left: staffLeft, right: staffRight, bottomY: trebleBottomY, lineSpacing: lineSpacing)
            drawTrebleClef(in: &context, x: staffLeft + stepHeight * 3.0, bottomY: trebleBottomY, step: stepHeight)
            drawKeySignature(in: &context, clef: .treble, startX: keySigStartX, spacing: keySigSpacing, bottomY: trebleBottomY, step: stepHeight)

            if prompt.isRest {
                drawRest(in: &context, rhythm: prompt.rhythmValue, centerX: noteCenterX, bottomY: trebleBottomY, step: stepHeight)
            } else {
                let pitches = prompt.treblePitches.isEmpty ? prompt.bassPitches : prompt.treblePitches
                drawPitches(pitches, clef: .treble, in: &context, centerX: noteCenterX, bottomY: trebleBottomY, step: stepHeight)
            }
        }
    }

    // MARK: - Staff Lines, Brace & Barline

    private func drawFiveLines(
        in context: inout GraphicsContext,
        left: CGFloat,
        right: CGFloat,
        bottomY: CGFloat,
        lineSpacing: CGFloat
    ) {
        var path = Path()
        for line in 0..<5 {
            let y = bottomY - CGFloat(line) * lineSpacing
            path.move(to: CGPoint(x: left, y: y))
            path.addLine(to: CGPoint(x: right, y: y))
        }
        context.stroke(path, with: .color(Color.secondary.opacity(0.65)), lineWidth: 1.0)
    }

    private func drawConnectingBarline(
        in context: inout GraphicsContext,
        x: CGFloat,
        topY: CGFloat,
        bottomY: CGFloat
    ) {
        var path = Path()
        path.move(to: CGPoint(x: x, y: topY))
        path.addLine(to: CGPoint(x: x, y: bottomY))
        context.stroke(path, with: .color(Color.primary.opacity(0.8)), lineWidth: 1.6)
    }

    private func drawGrandBrace(
        in context: inout GraphicsContext,
        x: CGFloat,
        topY: CGFloat,
        bottomY: CGFloat,
        step: CGFloat
    ) {
        let midY = (topY + bottomY) * 0.5
        let braceWidth = step * 2.4
        var path = Path()
        path.move(to: CGPoint(x: x, y: topY))
        path.addCurve(
            to: CGPoint(x: x - braceWidth, y: midY),
            control1: CGPoint(x: x - braceWidth * 1.15, y: topY + (midY - topY) * 0.30),
            control2: CGPoint(x: x - braceWidth * 0.15, y: topY + (midY - topY) * 0.78)
        )
        path.addCurve(
            to: CGPoint(x: x, y: bottomY),
            control1: CGPoint(x: x - braceWidth * 0.15, y: midY + (bottomY - midY) * 0.22),
            control2: CGPoint(x: x - braceWidth * 1.15, y: midY + (bottomY - midY) * 0.70)
        )
        context.stroke(path, with: .color(Color.primary.opacity(0.85)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
    }

    // MARK: - Vector Clefs

    private func drawTrebleClef(
        in context: inout GraphicsContext,
        x: CGFloat,
        bottomY: CGFloat,
        step: CGFloat
    ) {
        // G4 is 2 steps above bottom line (E4)
        let g4Y = bottomY - step * 2.0
        let topY = bottomY - step * 10.6
        let tailY = bottomY + step * 3.0

        var path = Path()
        // Inner G-spiral starting near G4
        path.move(to: CGPoint(x: x + step * 0.2, y: g4Y))
        path.addCurve(
            to: CGPoint(x: x - step * 1.35, y: g4Y - step * 1.3),
            control1: CGPoint(x: x - step * 0.9, y: g4Y + step * 0.2),
            control2: CGPoint(x: x - step * 1.45, y: g4Y - step * 0.5)
        )
        path.addCurve(
            to: CGPoint(x: x + step * 1.45, y: g4Y + step * 0.1),
            control1: CGPoint(x: x - step * 1.2, y: g4Y - step * 2.3),
            control2: CGPoint(x: x + step * 1.4, y: g4Y - step * 2.0)
        )
        path.addCurve(
            to: CGPoint(x: x - step * 1.55, y: bottomY - step * 0.2),
            control1: CGPoint(x: x + step * 1.55, y: g4Y + step * 2.0),
            control2: CGPoint(x: x - step * 1.3, y: bottomY + step * 1.1)
        )
        // Sweep up to top loop
        path.addCurve(
            to: CGPoint(x: x + step * 0.65, y: topY + step * 0.4),
            control1: CGPoint(x: x - step * 1.9, y: bottomY - step * 3.5),
            control2: CGPoint(x: x + step * 1.4, y: bottomY - step * 7.8)
        )
        path.addCurve(
            to: CGPoint(x: x - step * 0.15, y: topY + step * 1.6),
            control1: CGPoint(x: x + step * 0.2, y: topY - step * 0.5),
            control2: CGPoint(x: x - step * 0.6, y: topY + step * 0.2)
        )
        // Vertical spine down to bottom hook
        path.addLine(to: CGPoint(x: x + step * 0.15, y: tailY - step * 0.8))
        path.addCurve(
            to: CGPoint(x: x - step * 1.1, y: tailY - step * 0.6),
            control1: CGPoint(x: x + step * 0.2, y: tailY + step * 0.3),
            control2: CGPoint(x: x - step * 0.9, y: tailY + step * 0.3)
        )

        context.stroke(
            path,
            with: .color(Color.primary.opacity(0.85)),
            style: StrokeStyle(lineWidth: max(1.4, step * 0.34), lineCap: .round, lineJoin: .round)
        )
    }

    private func drawBassClef(
        in context: inout GraphicsContext,
        x: CGFloat,
        bottomY: CGFloat,
        step: CGFloat
    ) {
        // F3 is 6 diatonic steps above bottom line (G2)
        let f3Y = bottomY - step * 6.0

        // Starting bulb on F3
        let bulbRadius = step * 0.62
        let bulbRect = CGRect(
            x: x - step * 1.2 - bulbRadius,
            y: f3Y - bulbRadius,
            width: bulbRadius * 2,
            height: bulbRadius * 2
        )
        context.fill(Path(ellipseIn: bulbRect), with: .color(Color.primary.opacity(0.88)))

        var curve = Path()
        curve.move(to: CGPoint(x: x - step * 1.2, y: f3Y))
        curve.addCurve(
            to: CGPoint(x: x + step * 1.15, y: f3Y - step * 0.4),
            control1: CGPoint(x: x - step * 1.1, y: f3Y - step * 2.5),
            control2: CGPoint(x: x + step * 1.15, y: f3Y - step * 2.4)
        )
        curve.addCurve(
            to: CGPoint(x: x - step * 1.4, y: bottomY - step * 0.6),
            control1: CGPoint(x: x + step * 1.15, y: f3Y + step * 2.4),
            control2: CGPoint(x: x - step * 0.2, y: bottomY - step * 1.2)
        )

        context.stroke(
            curve,
            with: .color(Color.primary.opacity(0.85)),
            style: StrokeStyle(lineWidth: max(1.5, step * 0.38), lineCap: .round)
        )

        // Two dots straddling the F3 line (in spaces 3 and 4)
        let dotR = max(1.5, step * 0.34)
        let dotX = x + step * 1.95
        for dy in [-step, step] {
            let dotRect = CGRect(x: dotX - dotR, y: f3Y + dy - dotR, width: dotR * 2, height: dotR * 2)
            context.fill(Path(ellipseIn: dotRect), with: .color(Color.primary.opacity(0.88)))
        }
    }

    // MARK: - Key Signature

    private func drawKeySignature(
        in context: inout GraphicsContext,
        clef: StaffClef,
        startX: CGFloat,
        spacing: CGFloat,
        bottomY: CGFloat,
        step: CGFloat
    ) {
        let count = prompt.keySignature.accidentals
        guard count != 0 else { return }

        if count > 0 {
            let trebleSharps = [38, 35, 39, 36, 33, 37, 34] // F5, C5, G5, D5, A4, E5, B4
            let bassSharps = [24, 21, 25, 22, 19, 23, 20]   // F3, C3, G3, D3, A2, E3, B2
            let positions = (clef == .bass) ? bassSharps : trebleSharps
            let baseDiatonic = (clef == .bass) ? Self.bassBottomDiatonic : Self.trebleBottomDiatonic

            for idx in 0..<min(count, positions.count) {
                let y = yForDiatonic(positions[idx], baseDiatonic: baseDiatonic, bottomY: bottomY, step: step)
                drawAccidental(.sharp, in: &context, x: startX + CGFloat(idx) * spacing, y: y, step: step, color: Color.primary.opacity(0.85))
            }
        } else {
            let trebleFlats = [34, 37, 33, 36, 32, 35, 31] // B4, E5, A4, D5, G4, C5, F4
            let bassFlats = [20, 23, 19, 22, 18, 21, 17]   // B2, E3, A2, D3, G2, C3, F2
            let positions = (clef == .bass) ? bassFlats : trebleFlats
            let baseDiatonic = (clef == .bass) ? Self.bassBottomDiatonic : Self.trebleBottomDiatonic

            for idx in 0..<min(-count, positions.count) {
                let y = yForDiatonic(positions[idx], baseDiatonic: baseDiatonic, bottomY: bottomY, step: step)
                drawAccidental(.flat, in: &context, x: startX + CGFloat(idx) * spacing, y: y, step: step, color: Color.primary.opacity(0.85))
            }
        }
    }

    // MARK: - Notes, Ledger Lines, Stems & Flags

    private func drawPitches(
        _ pitches: [SpelledPitch],
        clef: StaffClef,
        in context: inout GraphicsContext,
        centerX: CGFloat,
        bottomY: CGFloat,
        step: CGFloat
    ) {
        guard !pitches.isEmpty else { return }

        let sorted = pitches.sorted { $0.diatonicNumber < $1.diatonicNumber }
        let baseDiatonic = (clef == .bass) ? Self.bassBottomDiatonic : Self.trebleBottomDiatonic
        let middleDiatonic = (clef == .bass) ? Self.bassMiddleDiatonic : Self.trebleMiddleDiatonic
        let topDiatonic = (clef == .bass) ? Self.bassTopDiatonic : Self.trebleTopDiatonic

        let noteWidth = step * 2.55
        let noteHeight = step * 1.85

        // Compute horizontal cluster offsets for adjacent 2nds
        var xOffsets = Array(repeating: CGFloat(0), count: sorted.count)
        let avgDiatonic = Double(sorted.map(\.diatonicNumber).reduce(0, +)) / Double(sorted.count)
        let stemUp = avgDiatonic < Double(middleDiatonic)

        for idx in 1..<sorted.count {
            if sorted[idx].diatonicNumber - sorted[idx - 1].diatonicNumber == 1 && xOffsets[idx - 1] == 0 {
                xOffsets[idx] = stemUp ? noteWidth * 0.92 : -noteWidth * 0.92
            }
        }

        // Draw ledger lines first
        let ledgerHalfWidth = noteWidth * 0.85
        var ledgerPath = Path()
        for (idx, pitch) in sorted.enumerated() {
            let d = pitch.diatonicNumber
            let noteX = centerX + xOffsets[idx]
            if d <= baseDiatonic - 2 {
                var lineD = baseDiatonic - 2
                while lineD >= d {
                    let y = yForDiatonic(lineD, baseDiatonic: baseDiatonic, bottomY: bottomY, step: step)
                    ledgerPath.move(to: CGPoint(x: noteX - ledgerHalfWidth, y: y))
                    ledgerPath.addLine(to: CGPoint(x: noteX + ledgerHalfWidth, y: y))
                    lineD -= 2
                }
            } else if d >= topDiatonic + 2 {
                var lineD = topDiatonic + 2
                while lineD <= d {
                    let y = yForDiatonic(lineD, baseDiatonic: baseDiatonic, bottomY: bottomY, step: step)
                    ledgerPath.move(to: CGPoint(x: noteX - ledgerHalfWidth, y: y))
                    ledgerPath.addLine(to: CGPoint(x: noteX + ledgerHalfWidth, y: y))
                    lineD += 2
                }
            }
        }
        context.stroke(ledgerPath, with: .color(Color.primary.opacity(0.75)), lineWidth: 1.2)

        // Draw accidentals if pitch differs from active key signature
        var accidentalSlot = 0
        for (idx, pitch) in sorted.enumerated() {
            let implied = impliedAccidental(for: pitch.letter, keySignature: prompt.keySignature)
            if pitch.accidental != implied {
                let y = yForDiatonic(pitch.diatonicNumber, baseDiatonic: baseDiatonic, bottomY: bottomY, step: step)
                let minOffset = min(0, xOffsets[idx])
                let accX = centerX + minOffset - noteWidth * 0.88 - CGFloat(accidentalSlot % 2) * (step * 1.9)
                drawAccidental(pitch.accidental, in: &context, x: accX, y: y, step: step, color: accentColor)
                accidentalSlot += 1
            }
        }

        // Draw noteheads
        let isHollow = (prompt.rhythmValue == .whole || prompt.rhythmValue == .half)
        var minY = CGFloat.greatestFiniteMagnitude
        var maxY = -CGFloat.greatestFiniteMagnitude

        for (idx, pitch) in sorted.enumerated() {
            let noteX = centerX + xOffsets[idx]
            let noteY = yForDiatonic(pitch.diatonicNumber, baseDiatonic: baseDiatonic, bottomY: bottomY, step: step)
            minY = min(minY, noteY)
            maxY = max(maxY, noteY)

            let ovalRect = CGRect(
                x: -noteWidth * 0.5,
                y: -noteHeight * 0.5,
                width: noteWidth,
                height: noteHeight
            )
            let rotation: Angle = prompt.rhythmValue == .whole ? .zero : .degrees(-18)
            var headPath = Path(ellipseIn: ovalRect)
            headPath = headPath.applying(CGAffineTransform(rotationAngle: CGFloat(rotation.radians)))
            headPath = headPath.applying(CGAffineTransform(translationX: noteX, y: noteY))

            if isHollow {
                context.stroke(headPath, with: .color(accentColor), lineWidth: max(1.6, step * 0.36))
            } else {
                context.fill(headPath, with: .color(accentColor))
            }
        }

        // Draw stem + flag for half/quarter/eighth
        if prompt.rhythmValue != .whole {
            let stemLength = max(step * 6.5, (maxY - minY) + step * 5.0)
            let stemX = stemUp ? (centerX + noteWidth * 0.44) : (centerX - noteWidth * 0.44)
            let stemStartY = stemUp ? maxY : minY
            let stemEndY = stemUp ? (minY - stemLength) : (maxY + stemLength)

            var stemPath = Path()
            stemPath.move(to: CGPoint(x: stemX, y: stemStartY))
            stemPath.addLine(to: CGPoint(x: stemX, y: stemEndY))
            context.stroke(stemPath, with: .color(accentColor), lineWidth: max(1.3, step * 0.28))

            if prompt.rhythmValue == .eighth {
                var flagPath = Path()
                flagPath.move(to: CGPoint(x: stemX, y: stemEndY))
                if stemUp {
                    flagPath.addCurve(
                        to: CGPoint(x: stemX + step * 2.1, y: stemEndY + step * 3.8),
                        control1: CGPoint(x: stemX + step * 1.4, y: stemEndY + step * 1.1),
                        control2: CGPoint(x: stemX + step * 2.4, y: stemEndY + step * 2.2)
                    )
                } else {
                    flagPath.addCurve(
                        to: CGPoint(x: stemX + step * 2.1, y: stemEndY - step * 3.8),
                        control1: CGPoint(x: stemX + step * 1.4, y: stemEndY - step * 1.1),
                        control2: CGPoint(x: stemX + step * 2.4, y: stemEndY - step * 2.2)
                    )
                }
                context.stroke(
                    flagPath,
                    with: .color(accentColor),
                    style: StrokeStyle(lineWidth: max(1.5, step * 0.34), lineCap: .round)
                )
            }
        }
    }

    // MARK: - Vector Rests

    private func drawRest(
        in context: inout GraphicsContext,
        rhythm: RhythmValue,
        centerX: CGFloat,
        bottomY: CGFloat,
        step: CGFloat
    ) {
        let restWidth = step * 2.4
        let restHeight = step * 1.0

        switch rhythm {
        case .whole:
            // Hangs from 4th line (6 steps above bottom)
            let line4Y = bottomY - step * 6.0
            let rect = CGRect(x: centerX - restWidth * 0.5, y: line4Y, width: restWidth, height: restHeight)
            context.fill(Path(rect), with: .color(accentColor))

        case .half:
            // Sits on 3rd line (4 steps above bottom)
            let line3Y = bottomY - step * 4.0
            let rect = CGRect(x: centerX - restWidth * 0.5, y: line3Y - restHeight, width: restWidth, height: restHeight)
            context.fill(Path(rect), with: .color(accentColor))

        case .quarter:
            let midY = bottomY - step * 4.0
            var path = Path()
            path.move(to: CGPoint(x: centerX - step * 0.6, y: midY - step * 2.8))
            path.addLine(to: CGPoint(x: centerX + step * 0.8, y: midY - step * 1.1))
            path.addLine(to: CGPoint(x: centerX - step * 0.7, y: midY + step * 0.4))
            path.addLine(to: CGPoint(x: centerX + step * 0.9, y: midY + step * 1.9))
            path.addCurve(
                to: CGPoint(x: centerX - step * 0.3, y: midY + step * 3.1),
                control1: CGPoint(x: centerX - step * 0.4, y: midY + step * 2.0),
                control2: CGPoint(x: centerX - step * 0.9, y: midY + step * 2.6)
            )
            context.stroke(
                path,
                with: .color(accentColor),
                style: StrokeStyle(lineWidth: max(1.6, step * 0.38), lineCap: .round, lineJoin: .round)
            )

        case .eighth:
            let midY = bottomY - step * 4.0
            let bulbR = step * 0.55
            let bulb = CGRect(x: centerX - step * 0.9 - bulbR, y: midY - step * 0.7 - bulbR, width: bulbR * 2, height: bulbR * 2)
            context.fill(Path(ellipseIn: bulb), with: .color(accentColor))

            var path = Path()
            path.move(to: CGPoint(x: centerX - step * 0.9, y: midY - step * 0.7))
            path.addCurve(
                to: CGPoint(x: centerX + step * 0.9, y: midY - step * 1.3),
                control1: CGPoint(x: centerX - step * 0.1, y: midY - step * 0.2),
                control2: CGPoint(x: centerX + step * 0.6, y: midY - step * 0.7)
            )
            path.addLine(to: CGPoint(x: centerX - step * 0.2, y: midY + step * 2.6))
            context.stroke(
                path,
                with: .color(accentColor),
                style: StrokeStyle(lineWidth: max(1.5, step * 0.34), lineCap: .round)
            )
        }
    }

    // MARK: - Vector Accidentals

    private func drawAccidental(
        _ accidental: Accidental,
        in context: inout GraphicsContext,
        x: CGFloat,
        y: CGFloat,
        step: CGFloat,
        color: Color
    ) {
        switch accidental {
        case .natural:
            var p = Path()
            let dx = step * 0.55
            let h = step * 2.1
            // Left vertical
            p.move(to: CGPoint(x: x - dx, y: y - h))
            p.addLine(to: CGPoint(x: x - dx, y: y + step * 0.85))
            // Right vertical
            p.move(to: CGPoint(x: x + dx, y: y - step * 0.85))
            p.addLine(to: CGPoint(x: x + dx, y: y + h))
            // Crossbars
            p.move(to: CGPoint(x: x - dx, y: y - step * 0.55))
            p.addLine(to: CGPoint(x: x + dx, y: y - step * 0.85))
            p.move(to: CGPoint(x: x - dx, y: y + step * 0.85))
            p.addLine(to: CGPoint(x: x + dx, y: y + step * 0.55))
            context.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: max(1.2, step * 0.28), lineCap: .round))

        case .sharp:
            var p = Path()
            let dx = step * 0.52
            let h = step * 2.0
            p.move(to: CGPoint(x: x - dx, y: y - h))
            p.addLine(to: CGPoint(x: x - dx, y: y + h))
            p.move(to: CGPoint(x: x + dx, y: y - h))
            p.addLine(to: CGPoint(x: x + dx, y: y + h))
            p.move(to: CGPoint(x: x - dx * 1.7, y: y - step * 0.45))
            p.addLine(to: CGPoint(x: x + dx * 1.7, y: y - step * 0.95))
            p.move(to: CGPoint(x: x - dx * 1.7, y: y + step * 0.95))
            p.addLine(to: CGPoint(x: x + dx * 1.7, y: y + step * 0.45))
            context.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: max(1.2, step * 0.28), lineCap: .round))

        case .flat:
            var p = Path()
            let stemX = x - step * 0.45
            p.move(to: CGPoint(x: stemX, y: y - step * 2.5))
            p.addLine(to: CGPoint(x: stemX, y: y + step * 1.0))
            p.addCurve(
                to: CGPoint(x: stemX, y: y - step * 0.45),
                control1: CGPoint(x: stemX + step * 1.75, y: y + step * 0.45),
                control2: CGPoint(x: stemX + step * 1.65, y: y - step * 1.15)
            )
            context.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: max(1.2, step * 0.28), lineCap: .round))

        case .doubleSharp:
            var p = Path()
            let r = step * 0.75
            p.move(to: CGPoint(x: x - r, y: y - r))
            p.addLine(to: CGPoint(x: x + r, y: y + r))
            p.move(to: CGPoint(x: x - r, y: y + r))
            p.addLine(to: CGPoint(x: x + r, y: y - r))
            context.stroke(p, with: .color(color), style: StrokeStyle(lineWidth: max(1.4, step * 0.34), lineCap: .round))

        case .doubleFlat:
            drawAccidental(.flat, in: &context, x: x - step * 0.85, y: y, step: step, color: color)
            drawAccidental(.flat, in: &context, x: x + step * 0.55, y: y, step: step, color: color)
        }
    }

    // MARK: - Helpers

    private func yForDiatonic(
        _ diatonicNumber: Int,
        baseDiatonic: Int,
        bottomY: CGFloat,
        step: CGFloat
    ) -> CGFloat {
        bottomY - CGFloat(diatonicNumber - baseDiatonic) * step
    }

    private func impliedAccidental(for letter: NoteLetter, keySignature: KeySignatureSpec) -> Accidental {
        let count = keySignature.accidentals
        if count > 0 {
            let sharpOrder: [NoteLetter] = [.f, .c, .g, .d, .a, .e, .b]
            if sharpOrder.prefix(count).contains(letter) {
                return .sharp
            }
        } else if count < 0 {
            let flatOrder: [NoteLetter] = [.b, .e, .a, .d, .g, .c, .f]
            if flatOrder.prefix(-count).contains(letter) {
                return .flat
            }
        }
        return .natural
    }
}
