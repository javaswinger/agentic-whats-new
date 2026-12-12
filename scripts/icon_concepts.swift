// Draws the four icon ideas of 2026-12-12 (three from Gemini, one from Claude) into docs/icon-concepts.
// Kept for the article; the real icon comes from make_app_icon.swift.
// Run: swift scripts/icon_concepts.swift
import AppKit
func rgb(_ h: UInt32, _ a: CGFloat = 1) -> CGColor { CGColor(srgbRed: CGFloat((h>>16)&255)/255, green: CGFloat((h>>8)&255)/255, blue: CGFloat(h&255)/255, alpha: a) }
let sp = CGColorSpace(name: CGColorSpace.sRGB)!
func grad(_ c: CGContext, _ a: CGColor, _ b: CGColor, _ p: CGPoint, _ q: CGPoint) {
  c.drawLinearGradient(CGGradient(colorsSpace: sp, colors: [a,b] as CFArray, locations: [0,1])!, start: p, end: q, options: [.drawsBeforeStartLocation,.drawsAfterEndLocation]) }
func rr(_ r: CGRect, _ k: CGFloat) -> CGPath { CGPath(roundedRect: r, cornerWidth: k, cornerHeight: k, transform: nil) }
// rounded play triangle, optically centred on p
func play(_ p: CGPoint, _ r: CGFloat, _ k: CGFloat) -> CGPath {
  let pts = [0,1,2].map { i -> CGPoint in let a = CGFloat(i)*2 * .pi/3; return CGPoint(x: p.x+cos(a)*r, y: p.y+sin(a)*r) }
  let m = CGMutablePath(); m.move(to: CGPoint(x: (pts[0].x+pts[1].x)/2, y: (pts[0].y+pts[1].y)/2))
  m.addArc(tangent1End: pts[1], tangent2End: pts[2], radius: k); m.addArc(tangent1End: pts[2], tangent2End: pts[0], radius: k); m.addArc(tangent1End: pts[0], tangent2End: pts[1], radius: k); m.closeSubpath(); return m }
func spark(_ p: CGPoint, _ r: CGFloat) -> CGPath { let m = CGMutablePath(); m.move(to: CGPoint(x: p.x, y: p.y+r))
  for i in 1...4 { let a = CGFloat.pi/2 - CGFloat(i) * .pi/2; m.addQuadCurve(to: CGPoint(x: p.x+cos(a)*r, y: p.y+sin(a)*r), control: CGPoint(x: p.x+cos(a + .pi/4)*r*0.16, y: p.y+sin(a + .pi/4)*r*0.16)) }; m.closeSubpath(); return m }
func star(_ p: CGPoint, _ r: CGFloat) -> CGPath { let m = CGMutablePath(); for i in 0..<10 { let a = CGFloat.pi/2+CGFloat(i) * .pi/5, q = i%2==0 ? r : r*0.45; let z = CGPoint(x: p.x+cos(a)*q, y: p.y+sin(a)*q); i==0 ? m.move(to: z) : m.addLine(to: z) }; m.closeSubpath(); return m }
func fill(_ c: CGContext, _ p: CGPath, _ col: CGColor) { c.setFillColor(col); c.addPath(p); c.fillPath() }
func gfill(_ c: CGContext, _ p: CGPath, _ a: CGColor, _ b: CGColor) { c.saveGState(); c.addPath(p); c.clip(); let r = p.boundingBox; grad(c,a,b,CGPoint(x: r.minX,y: r.maxY),CGPoint(x: r.maxX,y: r.minY)); c.restoreGState() }
let gold = rgb(0xFFD34E), M = CGPoint(x: 512, y: 512)
func A(_ c: CGContext) { grad(c, rgb(0x1D3235), rgb(0x0A1416), CGPoint(x:0,y:1024), CGPoint(x:0,y:0))
  let disc = CGPath(ellipseIn: CGRect(x: 192, y: 172, width: 600, height: 600), transform: nil)
  c.saveGState(); c.setShadow(offset: .zero, blur: 110, color: rgb(0x2FD6C8,0.55)); fill(c, disc, rgb(0x13918A)); c.restoreGState()
  gfill(c, disc, rgb(0x5FE6DA), rgb(0x0E6F74))
  c.addPath(CGPath(ellipseIn: CGRect(x: 199, y: 179, width: 586, height: 586), transform: nil)); c.setStrokeColor(rgb(0xFFFFFF,0.4)); c.setLineWidth(14); c.strokePath()
  fill(c, play(CGPoint(x: 516, y: 472), 205, 34), rgb(0xFFFFFF))
  c.saveGState(); c.setShadow(offset: .zero, blur: 50, color: rgb(0xFFD34E,0.7)); fill(c, spark(CGPoint(x: 788, y: 786), 150), gold); c.restoreGState() }
func B(_ c: CGContext) { grad(c, rgb(0x17A097), rgb(0x0C6A70), CGPoint(x:0,y:1024), CGPoint(x:0,y:0))
  let page = rr(CGRect(x: 202, y: 180, width: 620, height: 620), 110)
  c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -18), blur: 50, color: rgb(0,0.3)); fill(c, page, rgb(0xFFFFFF)); c.restoreGState()
  c.saveGState(); c.addPath(page); c.clip(); c.setFillColor(rgb(0x0B4550)); c.fill(CGRect(x: 202, y: 640, width: 620, height: 160)); c.restoreGState()
  for x in [352, 672] as [CGFloat] { fill(c, rr(CGRect(x: x-28, y: 722, width: 56, height: 150), 28), gold) }
  fill(c, play(CGPoint(x: 492, y: 410), 180, 32), rgb(0x13918A)) }
func C(_ c: CGContext) { grad(c, rgb(0x10333B), rgb(0x07181C), CGPoint(x:0,y:1024), CGPoint(x:0,y:0))
  for (r,a) in [(400,0.28),(300,0.55),(200,1.0)] as [(CGFloat,CGFloat)] { c.setStrokeColor(rgb(0x3CCFC4,a)); c.setLineWidth(34); c.strokeEllipse(in: CGRect(x: 512-r, y: 512-r, width: 2*r, height: 2*r)) }
  fill(c, play(CGPoint(x: 500, y: 512), 118, 20), rgb(0xFFFFFF))
  fill(c, CGPath(ellipseIn: CGRect(x: 512+283-52, y: 512+283-52, width: 104, height: 104), transform: nil), gold) }
let data = NSData(contentsOfFile: "WhatsNew/Resources/Fonts/Limelight-Regular.ttf")!
let cgf = CGFont(CGDataProvider(data: data)!)!
func glyph(_ s: String, _ size: CGFloat) -> CGPath { let f = CTFontCreateWithGraphicsFont(cgf, size, nil, nil); var u = Array(s.utf16), g = [CGGlyph](repeating: 0, count: u.count); CTFontGetGlyphsForCharacters(f,&u,&g,u.count); return CTFontCreatePathForGlyph(f,g[0],nil)! }
func D(_ c: CGContext) { grad(c, rgb(0x17A097), rgb(0x0B5560), CGPoint(x:0,y:1024), CGPoint(x:0,y:0))
  c.saveGState(); c.translateBy(x: 512, y: 60); for i in 0..<12 where i%2==0 { let a = CGFloat(i) * .pi/12 + .pi/24; let m = CGMutablePath(); m.move(to: .zero); m.addLine(to: CGPoint(x: cos(a)*1500, y: sin(a)*1500)); m.addLine(to: CGPoint(x: cos(a + .pi/12)*1500, y: sin(a + .pi/12)*1500)); m.closeSubpath(); fill(c,m,rgb(0xFFFFFF,0.08)) }; c.restoreGState()
  let n = glyph("N", 760), b = n.boundingBox; var t = CGAffineTransform(translationX: 490-b.midX, y: 440-b.midY); let p = n.copy(using: &t)!
  c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -12), blur: 30, color: rgb(0,0.3)); fill(c, p, rgb(0xFFFFFF)); c.restoreGState()
  fill(c, star(CGPoint(x: 800, y: 800), 130), gold) }
let all: [(String,(CGContext)->Void)] = [("1  Fresh play button",A),("2  Calendar play",B),("3  Radar",C),("4  Limelight N",D)]
let W = 2300, H = 900
let c = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: sp, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
c.setFillColor(rgb(0xF2F2F2)); c.fill(CGRect(x:0,y:0,width:W,height:H))
func put(_ d: (CGContext)->Void, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) { // own bitmap so shadows scale
  let i = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: sp, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; d(i)
  c.saveGState(); c.interpolationQuality = .high; c.addPath(rr(CGRect(x:x,y:y,width:s,height:s), s*0.225)); c.clip(); c.draw(i.makeImage()!, in: CGRect(x:x,y:y,width:s,height:s)); c.restoreGState() }
NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
for (i,(n,d)) in all.enumerated() { let x = CGFloat(60 + i*560)
  (n as NSString).draw(at: CGPoint(x: x, y: 810), withAttributes: [.font: NSFont.boldSystemFont(ofSize: 40), .foregroundColor: NSColor.black])
  put(d, x, 290, 480); put(d, x+20, 100, 120)
  c.setFillColor(rgb(0x1C1C1E)); c.fill(CGRect(x: x+220, y: 80, width: 260, height: 160)); put(d, x+290, 100, 120) }
try! NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/icon-concepts/4-gemini-ideas-chosen-1.png"))

for (name, d) in [("4-1-fresh-play", A), ("4-2-calendar", B), ("4-3-radar", C), ("4-4-limelight-n", D)] {
  let i = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: sp, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  i.addPath(rr(CGRect(x: 0, y: 0, width: 1024, height: 1024), 230)); i.clip(); d(i)
  try! NSBitmapImageRep(cgImage: i.makeImage()!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "docs/icon-concepts/\(name).png"))
}
