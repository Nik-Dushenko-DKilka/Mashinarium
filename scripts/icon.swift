// Draws the app icon in every size macOS asks for: icon.swift FOLDER.iconset
import AppKit

func color(_ hex: UInt32) -> NSColor {
    NSColor(
        srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

/// Four project tiles, one of them ready to run, on a 1024-point canvas.
func draw() {
    let plate = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: color(0x2E3031), ending: color(0x1A1B1C))!.draw(in: plate, angle: -90)
    for (index, origin) in [(262, 530), (530, 530), (262, 262), (530, 262)].enumerated() {
        let tile = NSRect(x: origin.0, y: origin.1, width: 232, height: 232)
        color(index == 3 ? 0x7FB58A : 0x565859).setFill()
        NSBezierPath(roundedRect: tile, xRadius: 52, yRadius: 52).fill()
    }
    let play = NSBezierPath()
    play.move(to: NSPoint(x: 612, y: 318))
    play.line(to: NSPoint(x: 612, y: 438))
    play.line(to: NSPoint(x: 708, y: 378))
    play.close()
    play.lineWidth = 22
    play.lineJoinStyle = .round
    color(0x1A1B1C).set()
    play.fill()
    play.stroke()
}

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let image = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: image)
        NSGraphicsContext.current!.cgContext.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
        draw()
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}
