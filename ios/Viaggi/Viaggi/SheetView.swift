// The pop-up screens: a new stamp, a night in a hotel, a missed departure,
// leaving without a stamp, the menu, and the end of the journey.
import SwiftUI
import ViaggiKit

struct SheetView: View {
    @Environment(AppModel.self) private var model
    let sheet: Sheet

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                switch sheet {
                case .stamp(let id): stamp(id)
                case .night: night()
                case .missed(let info): missed(info)
                case .left(let id): left(id)
                case .menu: menu()
                case .end: end()
                }
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.paper)
    }

    private func title(_ text: String) -> some View { Text(text).font(.system(size: 28, design: .serif)) }
    private func primary(_ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(label).frame(maxWidth: .infinity).padding(.vertical, 6) }.buttonStyle(.borderedProminent)
    }

    // MARK: Screens

    @ViewBuilder private func stamp(_ id: String) -> some View {
        let c = model.city(id), g = model.game!
        let left = g.challenge.targets.filter { !g.collected.contains($0) }.count
        Text(c.emoji).font(.system(size: 64)).frame(maxWidth: .infinity)
        title(c.name).frame(maxWidth: .infinity)
        if let fact = model.postcards[id] { Text(fact).font(.system(.title3, design: .serif)).multilineTextAlignment(.center).frame(maxWidth: .infinity) }
        Text(left > 0 ? "\(left) more stamp\(left == 1 ? "" : "s") to collect." : "🏁 That's the full set. Now hurry home to \(model.city(g.challenge.home).name)!")
            .font(.headline).foregroundStyle(left > 0 ? Palette.ink2 : Palette.go).frame(maxWidth: .infinity)
        primary("Back to the journey") { model.afterMove() }
    }

    @ViewBuilder private func night() -> some View {
        let g = model.game!, c = g.here, h = g.hotelCost(), forced = g.isNight, broke = h.total > g.remaining
        title(forced ? "No more departures today" : "Stay the night in \(c.name)?")
        Text(forced ? "It is \(fmtTime(c.tz, g.clock)) in \(c.name) and nothing leaves before morning. You have been booked into a hotel."
                    : "It is only \(fmtTime(c.tz, g.clock)). You will lose the rest of today.")
            .foregroundStyle(Palette.ink2)
        VStack(spacing: 8) {
            bill("Room", h.room); bill("Dinner and breakfast", h.meals)
            if h.transfer > 0 { bill("Hotel shuttle", h.transfer) }
            Divider(); bill("Total", h.total, bold: true)
        }
        .padding(14).background(Palette.card, in: RoundedRectangle(cornerRadius: 12))
        if broke { Text("You only have \(money(g.remaining)) left. With no room for the night, the journey ends here.").foregroundStyle(Palette.accent).bold() }
        primary(broke ? "End the journey" : "Good night · wake at 06:00") { model.sleep() }
        if !forced { Button("Not yet") { model.sheet = nil }.frame(maxWidth: .infinity) }
    }

    private func bill(_ label: String, _ amount: Int, bold: Bool = false) -> some View {
        HStack { Text(label); Spacer(); Text(money(amount)).monospaced() }.fontWeight(bold ? .bold : .regular)
    }

    @ViewBuilder private func missed(_ info: String) -> some View {
        let parts = info.split(separator: "|"), no = String(parts.first ?? ""), lost = Int(parts.last ?? "") ?? 0
        let g = model.game!
        title("You missed it")
        Text("The doors closed on \(no) before you got there. You are still in \(g.here.name), and it is now \(fmtTime(g.here.tz, g.clock)).")
        Text("You had a standard ticket, so the fare is lost (\(money(lost))) and you need to buy a new ticket to travel on.")
            .foregroundStyle(Palette.accent).bold()
        primary("Back to the board") { model.afterMove() }
    }

    @ViewBuilder private func left(_ id: String) -> some View {
        let c = model.city(id), g = model.game!
        title("You left \(c.name) without your stamp")
        Text("Doh! 🤦").font(.system(size: 44, weight: .heavy)).foregroundStyle(Palette.accent).frame(maxWidth: .infinity)
        Text("Your passport was not stamped in \(c.name). To complete the journey you will need to go back and get it. You are now in \(g.here.name).")
            .foregroundStyle(Palette.accent).bold()
        primary("Understood") { model.afterMove() }
    }

    @ViewBuilder private func menu() -> some View {
        let g = model.game!
        title(g.challenge.name)
        Text("\(g.collected.count) of \(g.challenge.targets.count) stamps · \(money(g.remaining)) left").foregroundStyle(Palette.ink2)
        primary("Keep playing") { model.sheet = nil }
        Button { g.quit(); model.afterMove() } label: { Text("End this journey and see my score").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
        Button { model.leave() } label: { Text("Abandon and return to the start").frame(maxWidth: .infinity) }.buttonStyle(.bordered)
    }

    @ViewBuilder private func end() -> some View {
        let g = model.game!, s = g.score(), ch = g.challenge
        let heading = s.won ? (ch.isTraining ? "Training complete" : "Home with a full passport!")
            : g.over == .timeout ? "Out of time" : g.over == .broke ? "Out of money" : "Journey abandoned"
        title(heading)
        if g.over == .broke { Text("🚶 It is a long walk home.").font(.title3) }
        HStack {
            ForEach(0..<3) { i in Image(systemName: i < s.stars ? "star.fill" : "star").foregroundStyle(i < s.stars ? .yellow : Palette.line) }
            Spacer()
            VStack(alignment: .trailing) { Text("\(s.points)").font(.largeTitle.monospaced()); Text("POINTS").font(.caption2) }
        }
        .font(.largeTitle)
        Text("Time \(fmtDur(s.hours * 60)) · spent \(money(s.spent)) · \(g.nights) night\(g.nights == 1 ? "" : "s")").monospaced()
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(g.log.enumerated()), id: \.offset) { _, entry in
                HStack {
                    Text("\(fmtDay(entry.tz, entry.t).prefix(3)) \(fmtTime(entry.tz, entry.t))").font(.caption.monospaced()).foregroundStyle(Palette.ink2)
                    Text("\(entry.icon) \(entry.text)").font(.caption)
                    Spacer()
                    if entry.cost != 0 { Text(money(entry.cost)).font(.caption.monospaced()) }
                }
            }
        }
        primary(ch.isTraining ? "Choose a journey" : "Play again") { model.leave() }
    }
}
