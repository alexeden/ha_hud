// Draws Resources/AppIcon.icns. Run from the repo root:
//     swift scripts/make-icon.swift
import AppKit

/// Draws on a 1024-point canvas, following the macOS icon grid.
func draw(_ context: CGContext) {
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(
        roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

    context.saveGState()
    context.setShadow(
        offset: CGSize(width: 0, height: -12), blur: 28,
        color: CGColor(gray: 0, alpha: 0.3))
    context.addPath(shape)
    context.fillPath()
    context.restoreGState()

    context.saveGState()
    context.addPath(shape)
    context.clip()
    let colors = [
        CGColor(srgbRed: 0.25, green: 0.76, blue: 0.96, alpha: 1),
        CGColor(srgbRed: 0.07, green: 0.33, blue: 0.73, alpha: 1),
    ]
    let gradient = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: colors as CFArray, locations: [0, 1])!
    context.drawLinearGradient(
        gradient, start: CGPoint(x: 512, y: 924),
        end: CGPoint(x: 512, y: 100), options: [])
    context.restoreGState()

    // The house.
    let house = CGMutablePath()
    house.move(to: CGPoint(x: 512, y: 770))
    house.addLine(to: CGPoint(x: 770, y: 545))
    house.addLine(to: CGPoint(x: 710, y: 545))
    house.addLine(to: CGPoint(x: 710, y: 270))
    house.addLine(to: CGPoint(x: 314, y: 270))
    house.addLine(to: CGPoint(x: 314, y: 545))
    house.addLine(to: CGPoint(x: 254, y: 545))
    house.closeSubpath()
    context.setFillColor(.white)
    context.setStrokeColor(.white)
    context.setLineJoin(.round)
    context.setLineWidth(40)
    context.addPath(house)
    context.drawPath(using: .fillStroke)

    // A power symbol on it.
    context.setStrokeColor(colors[1])
    context.setLineCap(.round)
    context.setLineWidth(46)
    let center = CGPoint(x: 512, y: 430)
    context.addArc(
        center: center, radius: 98, startAngle: .pi * 0.72,
        endAngle: .pi * 0.28, clockwise: false)
    context.strokePath()
    context.move(to: CGPoint(x: center.x, y: center.y + 118))
    context.addLine(to: CGPoint(x: center.x, y: center.y + 8))
    context.strokePath()
}

let iconset = FileManager.default.temporaryDirectory
    .appendingPathComponent("AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(
    at: iconset, withIntermediateDirectories: true)

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let context = CGContext(
            data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
            bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
        draw(context)
        let png = NSBitmapImageRep(cgImage: context.makeImage()!)
            .representation(using: .png, properties: [:])!
        let suffix = scale == 2 ? "@2x" : ""
        try png.write(
            to: iconset.appendingPathComponent(
                "icon_\(points)x\(points)\(suffix).png"))
    }
}

let iconutil = try Process.run(
    URL(fileURLWithPath: "/usr/bin/iconutil"),
    arguments: ["-c", "icns", iconset.path, "-o", "Resources/AppIcon.icns"])
iconutil.waitUntilExit()
exit(iconutil.terminationStatus)
