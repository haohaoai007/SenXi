#!/usr/bin/env swift
import AppKit
import Foundation

/// Generates a crisp macOS .iconset for 森息 (SenXi):
/// deep forest green squircle with refined botanical leaf + clean air breath curves.
let outputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/AppIcon.iconset"
let outputURL = URL(fileURLWithPath: outputPath, isDirectory: true)
try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)

let specs: [(filename: String, pixels: Int)] = [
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

func renderIcon(pixels: Int) -> Data? {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return nil }

    NSGraphicsContext.saveGraphicsState()
    guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext

    let s = CGFloat(pixels)
    let pad = s * 0.085
    let box = CGRect(x: pad, y: pad, width: s - pad * 2, height: s - pad * 2)
    let cornerRadius = box.width * 0.225

    // Background squircle with soft drop shadow
    cg.saveGState()
    let bgPath = NSBezierPath(roundedRect: box, xRadius: cornerRadius, yRadius: cornerRadius)
    bgPath.addClip()

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let colors = [
        NSColor(srgbRed: 0.106, green: 0.263, blue: 0.196, alpha: 1.0).cgColor, // #1B4332
        NSColor(srgbRed: 0.176, green: 0.416, blue: 0.310, alpha: 1.0).cgColor, // #2D6A4F
        NSColor(srgbRed: 0.239, green: 0.510, blue: 0.392, alpha: 1.0).cgColor  // #3D8264
    ] as CFArray
    if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0.0, 0.55, 1.0]) {
        cg.drawLinearGradient(
            gradient,
            start: CGPoint(x: box.minX, y: box.minY),
            end: CGPoint(x: box.maxX, y: box.maxY),
            options: []
        )
    }

    // Subtle botanical glow circle in top-right
    let glowColors = [
        NSColor(srgbRed: 0.85, green: 0.96, blue: 0.90, alpha: 0.20).cgColor,
        NSColor(srgbRed: 0.85, green: 0.96, blue: 0.90, alpha: 0.0).cgColor
    ] as CFArray
    if let radial = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
        let center = CGPoint(x: box.maxX - box.width * 0.22, y: box.maxY - box.height * 0.22)
        cg.drawRadialGradient(
            radial,
            startCenter: center,
            startRadius: 0,
            endCenter: center,
            endRadius: box.width * 0.55,
            options: []
        )
    }
    cg.restoreGState()

    // Crisp subtle inner rim
    let rimPath = NSBezierPath(
        roundedRect: box.insetBy(dx: s * 0.008, dy: s * 0.008),
        xRadius: cornerRadius * 0.96,
        yRadius: cornerRadius * 0.96
    )
    NSColor(white: 1.0, alpha: 0.18).setStroke()
    rimPath.lineWidth = max(1.0, s * 0.012)
    rimPath.stroke()

    // Minimalist leaf silhouette (warm paper white)
    let leaf = NSBezierPath()
    leaf.move(to: CGPoint(x: s * 0.30, y: s * 0.34))
    leaf.curve(
        to: CGPoint(x: s * 0.72, y: s * 0.72),
        controlPoint1: CGPoint(x: s * 0.28, y: s * 0.62),
        controlPoint2: CGPoint(x: s * 0.48, y: s * 0.76)
    )
    leaf.curve(
        to: CGPoint(x: s * 0.30, y: s * 0.34),
        controlPoint1: CGPoint(x: s * 0.72, y: s * 0.46),
        controlPoint2: CGPoint(x: s * 0.52, y: s * 0.30)
    )
    NSColor(srgbRed: 0.965, green: 0.976, blue: 0.965, alpha: 0.96).setFill()
    leaf.fill()

    // Leaf central vein cut-in (deep forest ink)
    let vein = NSBezierPath()
    vein.move(to: CGPoint(x: s * 0.27, y: s * 0.30))
    vein.curve(
        to: CGPoint(x: s * 0.63, y: s * 0.63),
        controlPoint1: CGPoint(x: s * 0.40, y: s * 0.41),
        controlPoint2: CGPoint(x: s * 0.52, y: s * 0.52)
    )
    NSColor(srgbRed: 0.14, green: 0.33, blue: 0.25, alpha: 1.0).setStroke()
    vein.lineWidth = max(1.2, s * 0.032)
    vein.lineCapStyle = .round
    vein.stroke()

    // Gentle clean-air breath arc below right
    let breeze = NSBezierPath()
    breeze.move(to: CGPoint(x: s * 0.36, y: s * 0.24))
    breeze.curve(
        to: CGPoint(x: s * 0.72, y: s * 0.28),
        controlPoint1: CGPoint(x: s * 0.48, y: s * 0.19),
        controlPoint2: CGPoint(x: s * 0.62, y: s * 0.22)
    )
    NSColor(srgbRed: 0.80, green: 0.95, blue: 0.87, alpha: 0.88).setStroke()
    breeze.lineWidth = max(1.2, s * 0.028)
    breeze.lineCapStyle = .round
    breeze.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

for spec in specs {
    if let data = renderIcon(pixels: spec.pixels) {
        let dest = outputURL.appendingPathComponent(spec.filename)
        try data.write(to: dest)
    }
}

print("Generated iconset at \(outputURL.path)")
