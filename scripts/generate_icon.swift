#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

struct IconGenerator {
    static func renderIcon(size: Int) -> NSImage {
        let s = CGFloat(size)
        let image = NSImage(size: NSSize(width: s, height: s))
        image.lockFocusFlipped(true)

        guard let ctx = NSGraphicsContext.current?.cgContext else {
            image.unlockFocus()
            return image
        }

        let scale = s / 1024.0
        ctx.scaleBy(x: scale, y: scale)
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)

        // 1. Outer macOS squircle background with drop shadow
        let iconRect = CGRect(x: 100, y: 100, width: 824, height: 824)
        let bgPath = CGPath(roundedRect: iconRect, cornerWidth: 185, cornerHeight: 185, transform: nil)

        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -18),
            blur: 32,
            color: NSColor(calibratedWhite: 0.0, alpha: 0.42).cgColor
        )
        ctx.addPath(bgPath)
        ctx.setFillColor(NSColor(calibratedRed: 0.09, green: 0.11, blue: 0.19, alpha: 1.0).cgColor)
        ctx.fillPath()
        ctx.restoreGState()

        // Clip inside squircle for background gradients
        ctx.saveGState()
        ctx.addPath(bgPath)
        ctx.clip()

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bgColors = [
            NSColor(calibratedRed: 0.10, green: 0.13, blue: 0.24, alpha: 1.0).cgColor,
            NSColor(calibratedRed: 0.16, green: 0.20, blue: 0.36, alpha: 1.0).cgColor
        ] as CFArray
        if let bgGrad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
            ctx.drawLinearGradient(
                bgGrad,
                start: CGPoint(x: 200, y: 100),
                end: CGPoint(x: 824, y: 924),
                options: []
            )
        }

        // Soft upper glow behind the note emblem
        let glowColors = [
            NSColor(calibratedRed: 0.22, green: 0.74, blue: 0.65, alpha: 0.22).cgColor,
            NSColor(calibratedRed: 0.22, green: 0.74, blue: 0.65, alpha: 0.0).cgColor
        ] as CFArray
        if let glowGrad = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(
                glowGrad,
                startCenter: CGPoint(x: 512, y: 280),
                startRadius: 0,
                endCenter: CGPoint(x: 512, y: 280),
                endRadius: 340,
                options: [.drawsBeforeStartLocation]
            )
        }

        // 2. Piano keyboard tray (1 octave: C D E F G A B)
        let trayRect = CGRect(x: 168, y: 438, width: 688, height: 392)
        let trayPath = CGPath(roundedRect: trayRect, cornerWidth: 34, cornerHeight: 34, transform: nil)
        ctx.addPath(trayPath)
        ctx.setFillColor(NSColor(calibratedRed: 0.05, green: 0.06, blue: 0.11, alpha: 0.92).cgColor)
        ctx.fillPath()

        let keyArea = trayRect.insetBy(dx: 16, dy: 16)
        let whiteCount = 7
        let gap: CGFloat = 5.0
        let whiteW = (keyArea.width - gap * CGFloat(whiteCount - 1)) / CGFloat(whiteCount)
        let whiteH = keyArea.height

        // Highlight C (0), E (2), G (4) to represent a C major triad
        let activeWhiteIndices: Set<Int> = [0, 2, 4]

        for idx in 0..<whiteCount {
            let kx = keyArea.minX + CGFloat(idx) * (whiteW + gap)
            let kRect = CGRect(x: kx, y: keyArea.minY, width: whiteW, height: whiteH)
            let kPath = CGPath(roundedRect: kRect, cornerWidth: 14, cornerHeight: 14, transform: nil)

            ctx.saveGState()
            ctx.addPath(kPath)
            ctx.clip()

            if activeWhiteIndices.contains(idx) {
                let activeColors = [
                    NSColor(calibratedRed: 0.28, green: 0.88, blue: 0.68, alpha: 1.0).cgColor,
                    NSColor(calibratedRed: 0.13, green: 0.72, blue: 0.56, alpha: 1.0).cgColor
                ] as CFArray
                if let grad = CGGradient(colorsSpace: colorSpace, colors: activeColors, locations: [0.0, 1.0]) {
                    ctx.drawLinearGradient(
                        grad,
                        start: CGPoint(x: kRect.midX, y: kRect.minY),
                        end: CGPoint(x: kRect.midX, y: kRect.maxY),
                        options: []
                    )
                }
            } else {
                let ivoryColors = [
                    NSColor(calibratedRed: 0.98, green: 0.99, blue: 1.00, alpha: 1.0).cgColor,
                    NSColor(calibratedRed: 0.86, green: 0.89, blue: 0.94, alpha: 1.0).cgColor
                ] as CFArray
                if let grad = CGGradient(colorsSpace: colorSpace, colors: ivoryColors, locations: [0.0, 1.0]) {
                    ctx.drawLinearGradient(
                        grad,
                        start: CGPoint(x: kRect.midX, y: kRect.minY),
                        end: CGPoint(x: kRect.midX, y: kRect.maxY),
                        options: []
                    )
                }
            }

            // Subtle bottom key lip
            ctx.setFillColor(NSColor(calibratedWhite: 0.0, alpha: 0.10).cgColor)
            ctx.fill(CGRect(x: kRect.minX, y: kRect.maxY - 12, width: kRect.width, height: 12))
            ctx.restoreGState()
        }

        // Black keys at boundaries after C(0), D(1), F(3), G(4), A(5)
        let blackBoundaries = [0, 1, 3, 4, 5]
        let blackW = whiteW * 0.60
        let blackH = whiteH * 0.58

        for boundary in blackBoundaries {
            let center = keyArea.minX + CGFloat(boundary + 1) * whiteW + (CGFloat(boundary) + 0.5) * gap
            let bRect = CGRect(x: center - blackW / 2.0, y: keyArea.minY - 2, width: blackW, height: blackH)
            let bPath = CGPath(roundedRect: bRect, cornerWidth: 10, cornerHeight: 10, transform: nil)

            ctx.saveGState()
            ctx.setShadow(
                offset: CGSize(width: 0, height: -5),
                blur: 8,
                color: NSColor(calibratedWhite: 0.0, alpha: 0.45).cgColor
            )
            ctx.addPath(bPath)
            ctx.setFillColor(NSColor(calibratedRed: 0.10, green: 0.11, blue: 0.16, alpha: 1.0).cgColor)
            ctx.fillPath()
            ctx.restoreGState()

            ctx.saveGState()
            ctx.addPath(bPath)
            ctx.clip()
            let blackColors = [
                NSColor(calibratedRed: 0.22, green: 0.24, blue: 0.32, alpha: 1.0).cgColor,
                NSColor(calibratedRed: 0.08, green: 0.09, blue: 0.13, alpha: 1.0).cgColor
            ] as CFArray
            if let grad = CGGradient(colorsSpace: colorSpace, colors: blackColors, locations: [0.0, 1.0]) {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: bRect.midX, y: bRect.minY),
                    end: CGPoint(x: bRect.midX, y: bRect.maxY),
                    options: []
                )
            }
            ctx.restoreGState()
        }

        // 3. Upper beamed eighth-note + beat pulse emblem
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -4),
            blur: 14,
            color: NSColor(calibratedRed: 0.18, green: 0.85, blue: 0.65, alpha: 0.35).cgColor
        )
        let noteColor = NSColor(calibratedRed: 0.96, green: 0.98, blue: 1.0, alpha: 1.0).cgColor
        ctx.setFillColor(noteColor)
        ctx.setStrokeColor(noteColor)

        // Two tilted oval noteheads
        func drawNotehead(center: CGPoint) {
            ctx.saveGState()
            ctx.translateBy(x: center.x, y: center.y)
            ctx.rotate(by: -0.32)
            let oval = CGRect(x: -30, y: -21, width: 60, height: 42)
            ctx.fillEllipse(in: oval)
            ctx.restoreGState()
        }

        let leftHead = CGPoint(x: 424, y: 342)
        let rightHead = CGPoint(x: 576, y: 318)
        drawNotehead(center: leftHead)
        drawNotehead(center: rightHead)

        // Stems
        ctx.setLineWidth(18)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: leftHead.x + 22, y: leftHead.y - 6))
        ctx.addLine(to: CGPoint(x: leftHead.x + 22, y: 204))
        ctx.move(to: CGPoint(x: rightHead.x + 22, y: rightHead.y - 6))
        ctx.addLine(to: CGPoint(x: rightHead.x + 22, y: 182))
        ctx.strokePath()

        // Angled top beam
        let beam = CGMutablePath()
        beam.move(to: CGPoint(x: leftHead.x + 13, y: 194))
        beam.addLine(to: CGPoint(x: rightHead.x + 31, y: 170))
        beam.addLine(to: CGPoint(x: rightHead.x + 31, y: 206))
        beam.addLine(to: CGPoint(x: leftHead.x + 13, y: 230))
        beam.closeSubpath()
        ctx.addPath(beam)
        ctx.fillPath()
        ctx.restoreGState()

        // 4 subtle beat LED dots flanking the emblem (left/right symmetry)
        let dotXs: [CGFloat] = [232, 276, 748, 792]
        for (i, dx) in dotXs.enumerated() {
            let isAccent = (i == 0 || i == 3)
            let r: CGFloat = isAccent ? 11 : 8
            ctx.setFillColor(
                isAccent
                    ? NSColor(calibratedRed: 0.28, green: 0.88, blue: 0.68, alpha: 0.90).cgColor
                    : NSColor(calibratedWhite: 1.0, alpha: 0.35).cgColor
            )
            ctx.fillEllipse(in: CGRect(x: dx - r, y: 280 - r, width: r * 2, height: r * 2))
        }

        // Subtle inner rim highlight on squircle
        ctx.addPath(bgPath)
        ctx.setStrokeColor(NSColor(calibratedWhite: 1.0, alpha: 0.14).cgColor)
        ctx.setLineWidth(4)
        ctx.strokePath()

        ctx.restoreGState()
        image.unlockFocus()
        return image
    }

    static func writePNG(_ image: NSImage, pixelSize: Int, to url: URL) throws {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelSize,
            pixelsHigh: pixelSize,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            throw NSError(domain: "IconGenerator", code: 1)
        }
        rep.size = NSSize(width: pixelSize, height: pixelSize)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
        NSGraphicsContext.restoreGraphicsState()
        guard let data = rep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "IconGenerator", code: 2)
        }
        try data.write(to: url)
    }
}

let args = CommandLine.arguments
let outDir = args.count > 1 ? args[1] : "Resources/AppIcon.iconset"
let fm = FileManager.default
try fm.createDirectory(atPath: outDir, withIntermediateDirectories: true)

let master = IconGenerator.renderIcon(size: 1024)
let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for (filename, px) in specs {
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(filename)
    try IconGenerator.writePNG(master, pixelSize: px, to: url)
}
print("Generated iconset at \(outDir)")
