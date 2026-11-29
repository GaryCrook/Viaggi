import CoreGraphics
import ImageIO
import Foundation
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func col(_ h: Int) -> CGColor { CGColor(colorSpace: cs, components: [Double((h>>16)&255)/255, Double((h>>8)&255)/255, Double(h&255)/255, 1])! }
let teal = col(0x18363C), cream = col(0xFDF1DA), gold = col(0xEDC04F), coral = col(0xD9805F)
ctx.setFillColor(teal); ctx.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
// Work in a 512-unit, y-down space centred like the sketch (sketch square 72...583 by 32...543).
let k = 1024.0 / 511
ctx.translateBy(x: 0, y: 1024); ctx.scaleBy(x: k, y: -k); ctx.translateBy(x: -72, y: -32)
ctx.setLineCap(.round); ctx.setLineJoin(.round)
// Gold arc
ctx.setStrokeColor(gold); ctx.setLineWidth(16)
ctx.addArc(center: CGPoint(x: 300, y: 302), radius: 124, startAngle: -.pi/2 - 0.04, endAngle: .pi/2 + 0.42, clockwise: true)
ctx.strokePath()
// Train
ctx.setFillColor(cream)
ctx.addPath(CGPath(roundedRect: CGRect(x: 252, y: 297, width: 152, height: 168), cornerWidth: 42, cornerHeight: 42, transform: nil)); ctx.fillPath()
ctx.setFillColor(teal)
ctx.addPath(CGPath(roundedRect: CGRect(x: 273, y: 320, width: 110, height: 53), cornerWidth: 12, cornerHeight: 12, transform: nil)); ctx.fillPath()
ctx.setFillColor(cream); ctx.fill(CGRect(x: 322, y: 318, width: 12, height: 57))
ctx.setFillColor(teal)
for x in [285.0, 371.0] { ctx.fillEllipse(in: CGRect(x: x - 11, y: 399, width: 22, height: 22)) }
ctx.setFillColor(coral)
ctx.addPath(CGPath(roundedRect: CGRect(x: 310, y: 433, width: 36, height: 10), cornerWidth: 5, cornerHeight: 5, transform: nil)); ctx.fillPath()
ctx.setStrokeColor(cream); ctx.setLineWidth(12)
ctx.move(to: CGPoint(x: 284, y: 462)); ctx.addLine(to: CGPoint(x: 271, y: 489))
ctx.move(to: CGPoint(x: 372, y: 462)); ctx.addLine(to: CGPoint(x: 385, y: 489)); ctx.strokePath()
// Plane: drawn nose-up, then tilted to point up and right
ctx.saveGState()
ctx.translateBy(x: 366, y: 200); ctx.rotate(by: 0.66); ctx.scaleBy(x: 0.84, y: 0.84)
let half: [CGPoint] = [CGPoint(x: 0, y: -112), CGPoint(x: 12, y: -104), CGPoint(x: 16, y: -88), CGPoint(x: 16, y: -30),
  CGPoint(x: 98, y: 14), CGPoint(x: 98, y: 32), CGPoint(x: 16, y: 10), CGPoint(x: 15, y: 62),
  CGPoint(x: 42, y: 84), CGPoint(x: 42, y: 98), CGPoint(x: 8, y: 88), CGPoint(x: 0, y: 92)]
let pts = half + half.reversed().dropFirst().dropLast().map { CGPoint(x: -$0.x, y: $0.y) }
ctx.addLines(between: pts); ctx.closePath()
ctx.setFillColor(cream); ctx.setStrokeColor(cream); ctx.setLineWidth(6)
ctx.drawPath(using: .fillStroke)
ctx.restoreGState()
let img = ctx.makeImage()!
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: CommandLine.arguments[1]) as CFURL, "public.png" as CFString, 1, nil)!
CGImageDestinationAddImage(dest, img, nil); print(CGImageDestinationFinalize(dest))
