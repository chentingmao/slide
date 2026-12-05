import AppKit

let size = 1024
guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: size,
    pixelsHigh: size,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("bitmap failed\n", stderr)
    exit(1)
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext
ctx.clear(CGRect(x: 0, y: 0, width: size, height: size))

let iconRect = CGRect(x: 88, y: 72, width: 848, height: 848)
ctx.setShadow(offset: CGSize(width: 0, height: -22), blur: 40, color: NSColor.black.withAlphaComponent(0.38).cgColor)
let bg = NSBezierPath(roundedRect: iconRect, xRadius: 196, yRadius: 196)
let gradient = NSGradient(colors: [
    NSColor(srgbRed: 0.29, green: 0.45, blue: 0.86, alpha: 1),
    NSColor(srgbRed: 0.10, green: 0.16, blue: 0.34, alpha: 1)
])!
gradient.draw(in: bg, angle: 270)
ctx.setShadow(offset: .zero, blur: 0, color: nil)

func card(_ rect: CGRect, fill: NSColor) {
    let path = NSBezierPath(roundedRect: rect, xRadius: 36, yRadius: 36)
    fill.setFill()
    path.fill()
}

let cardW: CGFloat = 548
let cardH: CGFloat = 352
let cx = iconRect.midX - cardW / 2
let cy = iconRect.midY - cardH / 2 - 8

card(CGRect(x: cx + 42, y: cy + 92, width: cardW, height: cardH), fill: NSColor(calibratedWhite: 1, alpha: 0.20))
card(CGRect(x: cx + 20, y: cy + 46, width: cardW, height: cardH), fill: NSColor(calibratedWhite: 1, alpha: 0.42))
card(CGRect(x: cx, y: cy, width: cardW, height: cardH), fill: NSColor.white)

NSColor(srgbRed: 0.29, green: 0.48, blue: 0.95, alpha: 1).setFill()
NSBezierPath(roundedRect: CGRect(x: cx + 52, y: cy + cardH - 108, width: 168, height: 22), xRadius: 11, yRadius: 11).fill()

NSColor(srgbRed: 0.86, green: 0.89, blue: 0.93, alpha: 1).setFill()
for i in 0..<3 {
    let y = cy + 78 + CGFloat(i) * 48
    let width = cardW - 104 - CGFloat(i == 2 ? 120 : 0)
    NSBezierPath(roundedRect: CGRect(x: cx + 52, y: y, width: width, height: 16), xRadius: 8, yRadius: 8).fill()
}

NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else {
    fputs("png failed\n", stderr)
    exit(1)
}
let out = URL(fileURLWithPath: CommandLine.arguments[1])
try png.write(to: out)
