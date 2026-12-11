// Draws the app icon (light, dark and tinted): a video camera on a tripod with a star on its body,
// in the spirit of Font Awesome's video-camera, in TV Remote's flat teal style.
// Run: swift scripts/make_app_icon.swift
import AppKit

let dir = "WhatsNew/Resources/Assets.xcassets/AppIcon.appiconset"
let size: CGFloat = 1024

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

struct Palette { let background: CGColor?; let camera, mount, badge, star: CGColor }

let light = Palette(background: rgb(0x13918A), camera: rgb(0xFFFFFF), mount: rgb(0x0B5560),
                    badge: rgb(0x0B5560), star: rgb(0xFFD34E))
let dark = Palette(background: rgb(0x0E1A1C), camera: rgb(0x3CCFC4), mount: rgb(0x13918A),
                   badge: rgb(0x0B5560), star: rgb(0xFFD34E))
// Tinted icons are grayscale on transparent; iOS applies the tint.
// The camera is drawn solid and faded as a whole, so overlapping shapes don't show seams.
let tinted = Palette(background: nil, camera: rgb(0xFFFFFF), mount: rgb(0xFFFFFF),
                     badge: rgb(0x000000, 0.0), star: rgb(0xFFFFFF))
let tintedCameraAlpha: CGFloat = 0.6

func roundedRect(_ c: CGContext, _ r: CGRect, _ radius: CGFloat) {
    c.addPath(CGPath(roundedRect: r, cornerWidth: radius, cornerHeight: radius, transform: nil))
    c.fillPath()
}

func star(_ c: CGContext, center p: CGPoint, radius r: CGFloat) {
    let path = CGMutablePath()
    for i in 0..<10 {
        let angle = CGFloat.pi / 2 + CGFloat(i) * .pi / 5, rad = i % 2 == 0 ? r : r * 0.45
        let point = CGPoint(x: p.x + cos(angle) * rad, y: p.y + sin(angle) * rad)
        i == 0 ? path.move(to: point) : path.addLine(to: point)
    }
    path.closeSubpath()
    c.addPath(path)
    c.fillPath()
}

func draw(_ palette: Palette, to name: String) {
    let c = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Core Graphics puts the origin bottom left; y values count from the bottom.
    if let bg = palette.background {
        c.setFillColor(bg)
        c.fill(CGRect(x: 0, y: 0, width: size, height: size))
    }
    // Everything below is drawn from the camera body's bottom-left corner; body and lens span
    // 560 across, tripod to body top 610 high, so this origin centers the drawing.
    c.translateBy(x: 232, y: 557)
    let isTinted = palette.background == nil
    if isTinted {
        c.setAlpha(tintedCameraAlpha)
        c.beginTransparencyLayer(auxiliaryInfo: nil)
    }

    // Tripod legs
    c.setStrokeColor(palette.camera)
    c.setLineWidth(40)
    c.setLineCap(.round)
    let top = CGPoint(x: 200, y: -40)
    for foot in [CGPoint(x: 30, y: -330), CGPoint(x: 200, y: -350), CGPoint(x: 370, y: -330)] {
        c.move(to: top)
        c.addLine(to: foot)
        c.strokePath()
    }
    // Tripod head
    c.setFillColor(palette.mount)
    roundedRect(c, CGRect(x: 140, y: -70, width: 120, height: 90), 20)
    // Body
    c.setFillColor(palette.camera)
    roundedRect(c, CGRect(x: 0, y: 0, width: 400, height: 260), 56)
    // Lens, flaring out to the right
    let lens = CGMutablePath()
    lens.move(to: CGPoint(x: 380, y: 90))
    lens.addLine(to: CGPoint(x: 560, y: 10))
    lens.addLine(to: CGPoint(x: 560, y: 250))
    lens.addLine(to: CGPoint(x: 380, y: 170))
    lens.closeSubpath()
    c.addPath(lens)
    c.fillPath()
    // Star badge on the body. The tinted icon cuts the badge out so the star stands alone.
    let badge = CGRect(x: 100, y: 30, width: 200, height: 200)
    if isTinted {
        c.setBlendMode(.clear)
        c.fillEllipse(in: badge)
        c.setBlendMode(.normal)
        c.endTransparencyLayer()
        c.setAlpha(1)
    } else {
        c.setFillColor(palette.badge)
        c.fillEllipse(in: badge)
    }
    c.setFillColor(palette.star)
    star(c, center: CGPoint(x: 200, y: 125), radius: 86)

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
