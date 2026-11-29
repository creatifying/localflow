import AppKit
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let p = CGFloat(pixels)
        let bounds = NSRect(x: p * 0.07, y: p * 0.07, width: p * 0.86, height: p * 0.86)
        let background = NSBezierPath(roundedRect: bounds, xRadius: p * 0.20, yRadius: p * 0.20)
        NSGradient(starting: NSColor(calibratedRed: 0.08, green: 0.31, blue: 0.30, alpha: 1), ending: NSColor(calibratedRed: 0.03, green: 0.12, blue: 0.15, alpha: 1))!.draw(in: background, angle: -70)
        let heights: [CGFloat] = [0.14, 0.29, 0.45, 0.33, 0.54, 0.29, 0.14]
        for (i, h) in heights.enumerated() {
            NSColor(calibratedRed: 0.55, green: 0.96, blue: 0.79, alpha: 1).setFill()
            let rect = NSRect(x: p * (0.25 + CGFloat(i) * 0.075), y: p * (0.5 - h / 2), width: p * 0.045, height: p * h)
            NSBezierPath(roundedRect: rect, xRadius: p * 0.023, yRadius: p * 0.023).fill()
        }
        NSGraphicsContext.restoreGraphicsState()
        let suffix = scale == 2 ? "@2x" : ""
        try bitmap.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("icon_\(size)x\(size)\(suffix).png"))
    }
}
