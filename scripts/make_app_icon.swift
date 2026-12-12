// Draws the app icon (light, dark and tinted): a glowing teal play button with a gold "new" sparkle.
// The idea came from Gemini; the other candidates are in docs/icon-concepts (scripts/icon_concepts.swift).
// Run: swift scripts/make_app_icon.swift
import AppKit

let dir = "WhatsNew/Resources/Assets.xcassets/AppIcon.appiconset"
let size: CGFloat = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// Background from top to bottom; nil for the tinted icon, which is grayscale on transparent (iOS adds the tint).
struct Palette { let background: (top: CGColor, bottom: CGColor)? }

let light = Palette(background: (rgb(0x1D3235), rgb(0x0A1416)))
let dark = Palette(background: (rgb(0x101C1E), rgb(0x04090A)))
let tinted = Palette(background: nil)

func gradient(_ c: CGContext, _ a: CGColor, _ b: CGColor, from: CGPoint, to: CGPoint) {
    c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [a, b] as CFArray, locations: [0, 1])!,
                         start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
}

func fill(_ c: CGContext, _ path: CGPath, _ color: CGColor, glow: CGColor? = nil, blur: CGFloat = 0) {
    c.saveGState()
    if let glow { c.setShadow(offset: .zero, blur: blur, color: glow) }
    c.setFillColor(color)
    c.addPath(path)
    c.fillPath()
    c.restoreGState()
}

/// A triangle pointing right, with rounded corners.
func playTriangle(center p: CGPoint, radius r: CGFloat, corner: CGFloat) -> CGPath {
    let points = (0..<3).map { i -> CGPoint in
        let angle = CGFloat(i) * 2 * .pi / 3
        return CGPoint(x: p.x + cos(angle) * r, y: p.y + sin(angle) * r)
    }
    let path = CGMutablePath()
    path.move(to: CGPoint(x: (points[0].x + points[1].x) / 2, y: (points[0].y + points[1].y) / 2))
    for i in 1...3 { path.addArc(tangent1End: points[i % 3], tangent2End: points[(i + 1) % 3], radius: corner) }
    path.closeSubpath()
    return path
}

/// A four-pointed sparkle.
func sparkle(center p: CGPoint, radius r: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.move(to: CGPoint(x: p.x, y: p.y + r))
    for i in 1...4 {
        let angle = CGFloat.pi / 2 - CGFloat(i) * .pi / 2, between = angle + .pi / 4
        path.addQuadCurve(to: CGPoint(x: p.x + cos(angle) * r, y: p.y + sin(angle) * r),
                          control: CGPoint(x: p.x + cos(between) * r * 0.16, y: p.y + sin(between) * r * 0.16))
    }
    path.closeSubpath()
    return path
}

func draw(_ palette: Palette, to name: String) {
    let c = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                      space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Core Graphics puts the origin bottom left; y values count from the bottom.
    let button = CGRect(x: 192, y: 172, width: 600, height: 600)
    let disc = CGPath(ellipseIn: button, transform: nil)
    let play = playTriangle(center: CGPoint(x: 516, y: 472), radius: 205, corner: 34)
    let spark = sparkle(center: CGPoint(x: 788, y: 786), radius: 150)

    if let background = palette.background {
        gradient(c, background.top, background.bottom, from: CGPoint(x: 0, y: size), to: .zero)
        fill(c, disc, rgb(0x13918A), glow: rgb(0x2FD6C8, 0.55), blur: 110)
        c.saveGState()
        c.addPath(disc)
        c.clip()
        gradient(c, rgb(0x5FE6DA), rgb(0x0E6F74), from: CGPoint(x: button.minX, y: button.maxY),
                 to: CGPoint(x: button.maxX, y: button.minY))
        c.restoreGState()
        // Rim, like the edge of a glass button
        c.setStrokeColor(rgb(0xFFFFFF, 0.4))
        c.setLineWidth(14)
        c.strokeEllipse(in: button.insetBy(dx: 7, dy: 7))
        fill(c, play, rgb(0xFFFFFF))
        fill(c, spark, rgb(0xFFD34E), glow: rgb(0xFFD34E, 0.7), blur: 50)
    } else {
        // The triangle is cut out of a fainter button, so it and the sparkle stay clear in any tint.
        fill(c, disc, rgb(0xFFFFFF, 0.6))
        c.setBlendMode(.clear)
        fill(c, play, rgb(0x000000))
        c.setBlendMode(.normal)
        fill(c, spark, rgb(0xFFFFFF))
    }

    let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(dir)/\(name)"))
}

try! FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
draw(light, to: "AppIcon.png")
draw(dark, to: "AppIcon-dark.png")
draw(tinted, to: "AppIcon-tinted.png")
try! """
{
  "images" : [
    { "filename" : "AppIcon.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" },
    { "appearances" : [ { "appearance" : "luminosity", "value" : "dark" } ], "filename" : "AppIcon-dark.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" },
    { "appearances" : [ { "appearance" : "luminosity", "value" : "tinted" } ], "filename" : "AppIcon-tinted.png", "idiom" : "universal", "platform" : "ios", "size" : "1024x1024" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}

""".write(toFile: "\(dir)/Contents.json", atomically: true, encoding: .utf8)
print("Wrote the app icon to \(dir)")
