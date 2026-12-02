// A traditional platform clock: dark case, brass bezel, Roman numerals. It
// glows amber at night, when nothing departs, since a dial cannot tell 8 in the
// morning from 8 in the evening.
import SwiftUI
import ViaggiKit

struct StationClock: View {
    let tz: String
    let ms: Millis
    var size: CGFloat = 72

    var body: some View {
        let p = local(tz, ms)
        let night = p.minutes >= 22 * 60 || p.minutes < 6 * 60
        VStack(spacing: 2) {
            Canvas { ctx, size in
                let r = min(size.width, size.height) / 2, c = CGPoint(x: size.width / 2, y: size.height / 2)
                func circle(_ radius: CGFloat) -> Path { Path(ellipseIn: CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2)) }
                ctx.fill(circle(r), with: .color(Color(red: 0.086, green: 0.149, blue: 0.122)))
                ctx.stroke(circle(r * 0.9), with: .color(Color(red: 0.69, green: 0.553, blue: 0.341)), lineWidth: r * 0.05)
                ctx.fill(circle(r * 0.85), with: .color(night ? Color(red: 1, green: 0.914, blue: 0.659) : Color(red: 0.984, green: 0.969, blue: 0.918)))
                for i in 0..<60 {
                    let a = Double(i) * .pi / 30, long = i % 5 == 0
                    var tick = Path()
                    tick.move(to: CGPoint(x: c.x + sin(a) * r * 0.8, y: c.y - cos(a) * r * 0.8))
                    tick.addLine(to: CGPoint(x: c.x + sin(a) * r * (long ? 0.7 : 0.76), y: c.y - cos(a) * r * (long ? 0.7 : 0.76)))
                    ctx.stroke(tick, with: .color(.black), lineWidth: long ? r * 0.035 : r * 0.015)
                }
                let numerals = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
                for (i, label) in numerals.enumerated() {
                    let a = Double(i) * .pi / 6
                    ctx.draw(Text(label).font(.system(size: r * 0.16, weight: .bold, design: .serif)),
                             at: CGPoint(x: c.x + sin(a) * r * 0.56, y: c.y - cos(a) * r * 0.56))
                }
                func hand(_ angle: Double, _ length: CGFloat, _ width: CGFloat) {
                    var h = Path()
                    h.move(to: CGPoint(x: c.x - sin(angle) * r * 0.1, y: c.y + cos(angle) * r * 0.1))
                    h.addLine(to: CGPoint(x: c.x + sin(angle) * r * length, y: c.y - cos(angle) * r * length))
                    ctx.stroke(h, with: .color(.black), style: StrokeStyle(lineWidth: width, lineCap: .round))
                }
                hand(Double(p.minutes % 720) / 720 * 2 * .pi, 0.42, r * 0.09)
                hand(Double(p.min) / 60 * 2 * .pi, 0.66, r * 0.05)
                ctx.fill(circle(r * 0.06), with: .color(.black))
            }
            .frame(width: size, height: size)
            .shadow(color: night ? .orange.opacity(0.8) : .black.opacity(0.2), radius: night ? 6 : 2)
            Text(fmtTime(tz, ms)).font(.system(.headline, design: .monospaced))
            Text(p.h < 12 ? "MORNING" : p.h < 18 ? "AFTERNOON" : p.h < 22 ? "EVENING" : "NIGHT")
                .font(.system(size: 9, weight: .semibold)).foregroundStyle(Palette.ink2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(fmtTime(tz, ms)) local time")
    }
}
