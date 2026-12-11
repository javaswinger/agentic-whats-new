// Draws the app icon (light, dark and tinted) in TV Remote's style: a TV screen with a play
// button and a "new" sparkle. Run: swift scripts/make_app_icon.swift
import AppKit

let dir = "WhatsNew/Resources/Assets.xcassets/AppIcon.appiconset"
let size: CGFloat = 1024

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

struct Palette { let background: CGColor?; let screen, play, stand, sparkle: CGColor }

let light = Palette(background: rgb(0x13918A), screen: rgb(0xFFFFFF), play: rgb(0x0B5560),
                    stand: rgb(0xFFFFFF), sparkle: rgb(0xFFD34E))
let dark = Palette(background: rgb(0x0E1A1C), screen: rgb(0x13918A), play: rgb(0xFFFFFF),
                   stand: rgb(0x13918A), sparkle: rgb(0xFFD34E))
// Tinted icons are grayscale on transparent; iOS applies the tint.
let tinted = Palette(background: nil, screen: rgb(0xFFFFFF, 0.55), play: rgb(0xFFFFFF),
                     stand: rgb(0xFFFFFF, 0.55), sparkle: rgb(0xFFFFFF))

func sparkle(_ c: CGContext, center: CGPoint, radius r: CGFloat) {
    let w = r * 0.28
    let p = CGMutablePath()
    p.move(to: CGPoint(x: center.x, y: center.y + r))
    p.addQuadCurve(to: CGPoint(x: center.x + r, y: center.y), control: CGPoint(x: center.x + w, y: center.y + w))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y - r), control: CGPoint(x: center.x + w, y: center.y - w))
    p.addQuadCurve(to: CGPoint(x: center.x - r, y: center.y), control: CGPoint(x: center.x - w, y: center.y - w))
    p.addQuadCurve(to: CGPoint(x: center.x, y: center.y + r), control: CGPoint(x: center.x - w, y: center.y + w))
    c.addPath(p)
    c.fillPath()
}

func draw(_ palette: Palette, to name: String) {
    let c = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Core Graphics puts the origin bottom left; y values below count from the bottom.
    if let bg = palette.background {
        c.setFillColor(bg)
        c.fill(CGRect(x: 0, y: 0, width: size, height: size))
    }
    // Stand
    c.setFillColor(palette.stand)
    c.addPath(CGPath(roundedRect: CGRect(x: 372, y: 196, width: 280, height: 44), cornerWidth: 22, cornerHeight: 22, transform: nil))
    c.fillPath()
    c.fill(CGRect(x: 482, y: 230, width: 60, height: 80))
    // Screen
    c.setFillColor(palette.screen)
    c.addPath(CGPath(roundedRect: CGRect(x: 172, y: 290, width: 680, height: 460), cornerWidth: 72, cornerHeight: 72, transform: nil))
    c.fillPath()
    // Play button
    c.setFillColor(palette.play)
    c.fillEllipse(in: CGRect(x: 512 - 130, y: 520 - 130, width: 260, height: 260))
    c.setFillColor(palette.screen)
    let tri = CGMutablePath()
    tri.move(to: CGPoint(x: 476, y: 586))
    tri.addLine(to: CGPoint(x: 476, y: 454))
    tri.addLine(to: CGPoint(x: 590, y: 520))
    tri.closeSubpath()
    c.addPath(tri)
    c.fillPath()
    // "New" sparkles at the screen's top right corner
    c.setFillColor(palette.sparkle)
    sparkle(c, center: CGPoint(x: 820, y: 770), radius: 130)
    sparkle(c, center: CGPoint(x: 690, y: 860), radius: 58)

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
