// The right-hand (or lower) page: where you are, the clock, your stamps, and
// the departure board.
import SwiftUI
import ViaggiKit

struct PanelPane: View {
    @Environment(AppModel.self) private var model
    let game: Game
    var compact = false
    @State private var scroll = ScrollPosition(edge: .top)

    init(game: Game, compact: Bool = false) { self.game = game; self.compact = compact }

    var body: some View {
        let g = game
        let _ = model.revision
        let c = g.here
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12, pinnedViews: [.sectionHeaders]) {
                if let latest = g.news.last {
                    HStack(alignment: .top, spacing: 8) {
                        Text("NEWS").font(.caption2.monospaced().weight(.bold)).foregroundStyle(Palette.amber)
                        Text(latest.text).font(.footnote).foregroundStyle(.white)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10).background(Palette.ink)
                }
                ForEach(model.notes, id: \.self) { note in
                    Text(note).font(.footnote).padding(10).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Palette.ink.opacity(0.08), in: RoundedRectangle(cornerRadius: 10)).padding(.horizontal, 14)
                }
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(placeLabel(g).uppercased()).font(.caption.weight(.bold)).foregroundStyle(Palette.accent)
                        Text(c.name).font(.system(size: compact ? 26 : 34, design: .serif))
                        Text("\(fmtDay(c.tz, model.travelling?.clock ?? g.clock)) · local time").font(.subheadline).foregroundStyle(Palette.ink2)
                    }
                    Spacer()
                    StationClock(tz: model.travelling?.to.tz ?? c.tz, ms: model.travelling?.clock ?? g.clock, size: compact ? 52 : 72)
                }
                .padding(.horizontal, 16)

                if !compact { PassportStrip(game: game).padding(.horizontal, 16) }

                // The two buttons stick to the top once you scroll down the board.
                Section {
                    DepartureBoard(game: game)
                    // On small screens the stamps come after the board, which is what you need first.
                    if compact { PassportStrip(game: game).padding(.horizontal, 16).padding(.bottom, 12) }
                } header: {
                    actions(g)
                }
            }
            .padding(.top, 8)
        }
        .scrollPosition($scroll)
        // Arriving somewhere new starts its page from the top, not where the last board was left.
        .onChange(of: g.city) { scroll.scrollTo(edge: .top) }
        .background(Palette.paper)
    }

    /// Get your passport stamped, or stay the night.
    private func actions(_ g: Game) -> some View {
        let plan = g.visitPlan(), hotel = g.hotelCost()
        return HStack(spacing: 8) {
            Button { model.stamp() } label: {
                actionLabel("\(g.here.emoji) Get passport stamped", plan.why ?? "\(fmtDur(Double(plan.mins))) · \(money(plan.cost))")
            }
            .buttonStyle(.borderedProminent).disabled(plan.why != nil)
            Button { model.sheet = .night } label: {
                actionLabel("🛏 Stay the night", "Hotel \(money(hotel.total)) · wake at 06:00")
            }
            .buttonStyle(.bordered)
        }
        .disabled(model.travelling != nil)
        .padding(.horizontal, 16).padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .background(Palette.paper)  // the board slides underneath
    }

    private func actionLabel(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(detail).font(.caption2)
        }
        .lineLimit(1).minimumScaleFactor(0.75)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func placeLabel(_ g: Game) -> String {
        switch g.place {
        case .airport: "Airport · \(g.here.apt)"
        case .port: "Ferry port · \(g.port?.name ?? "")"
        case .city: g.world.modes.contains(.air) ? "City centre" : "Central station"
        }
    }
}

/// The cities on your list, stamped or not.
struct PassportStrip: View {
    @Environment(AppModel.self) private var model
    let game: Game

    var body: some View {
        let g = game
        let _ = model.revision
        HStack(spacing: 10) {
            ForEach(g.stampCities, id: \.self) { id in
                let c = model.city(id), done = g.collected.contains(id), due = id == g.city && !done
                VStack(spacing: 3) {
                    Text(c.emoji).font(.system(size: 18)).grayscale(done ? 0 : 1).opacity(done ? 1 : 0.5)
                        .frame(width: 38, height: 38)
                        .overlay(Circle().stroke(done ? Palette.go : due ? Palette.accent : Palette.line,
                                                 style: StrokeStyle(lineWidth: 2, dash: done ? [] : [3, 3])))
                    Text(c.name).font(.system(size: 9, weight: .semibold)).foregroundStyle(done ? Palette.go : Palette.ink2).lineLimit(1)
                }
                .frame(width: 58)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.line))
    }
}

/// Departures from where you are, one row per destination; tap a row for every option today.
struct DepartureBoard: View {
    @Environment(AppModel.self) private var model
    let game: Game

    var body: some View {
        let g = game
        let _ = model.revision
        let wanted = Set(g.stampCities.filter { !g.collected.contains($0) } + [g.challenge.home])
        let groups = grouped(g.board())
        VStack(alignment: .leading, spacing: 0) {
            Text("DEPARTURES").font(.system(.subheadline, design: .monospaced).weight(.semibold)).tracking(3)
                .foregroundStyle(Palette.amber).padding(14)
            if groups.isEmpty {
                Text("Nothing more leaves tonight.").font(.subheadline).foregroundStyle(.gray).padding(20)
            }
            ForEach(groups, id: \.to) { group in
                row(group, wanted: wanted.contains(group.to))
                if model.openDestination == group.to {
                    ForEach(group.rows) { option($0) }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.board, in: UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18))
        // Keep row highlights inside the board, not out under a side strip or the Dynamic Island.
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 18, topTrailingRadius: 18))
        .disabled(model.travelling != nil)
    }

    struct Group { let to: String; let rows: [BoardRow]; let lead: BoardRow }

    private func grouped(_ rows: [BoardRow]) -> [Group] {
        var order: [String] = [], byDest: [String: [BoardRow]] = [:]
        for r in rows { if byDest[r.leg.to] == nil { order.append(r.leg.to) }; byDest[r.leg.to, default: []].append(r) }
        return order.map { to in
            let rs = byDest[to]!
            return Group(to: to, rows: rs, lead: rs.first { $0.bookable } ?? rs.first { $0.tight != nil } ?? rs.first { $0.why == nil } ?? rs[0])
        }.sorted { $0.lead.dep < $1.lead.dep }
    }

    private func row(_ group: Group, wanted: Bool) -> some View {
        let g = game, lead = group.lead, leg = lead.leg, dest = model.city(group.to)
        let dim = !lead.bookable && lead.tight == nil
        let status = lead.status == "cancelled" ? "CANCELLED · " : lead.status == "delayed" ? "DELAYED · " : lead.tight != nil ? "RUN FOR IT · " : lead.why == "late" ? "TOO LATE · " : ""
        return Button {
            withAnimation { model.openDestination = model.openDestination == group.to ? nil : group.to }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(fmtTime(g.here.tz, lead.dep)).font(.system(.body, design: .monospaced).weight(.semibold))
                    .foregroundStyle(lead.status == "cancelled" ? Palette.cancelled : lead.status == "delayed" ? Palette.delayed : dim ? .gray : Palette.amber)
                VStack(alignment: .leading, spacing: 2) {
                    Text(dest.name.uppercased() + (wanted ? " ★" : "")).font(.system(.subheadline, design: .monospaced).weight(.semibold))
                        .foregroundStyle(dim ? .gray : .white)
                    Text("\(status)\(leg.sleeper ? "🌙" : leg.mode == .air ? "✈︎" : leg.mode == .rail ? "🚆" : "⛴️") \(leg.no) · \(fmtDur(Double(leg.durMin)))\(group.rows.count > 1 ? " · \(group.rows.count) today" : "")")
                        .font(.caption.monospaced()).foregroundStyle(status.isEmpty ? .gray : Palette.late)
                }
                Spacer()
                Text(money(lead.total)).font(.system(.subheadline, design: .monospaced).weight(.semibold)).foregroundStyle(dim ? .gray : .white)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(model.openDestination == group.to ? Palette.board2 : .clear)
            .contentShape(Rectangle())  // the whole row is tappable, not just its text
        }
        .buttonStyle(.plain)
    }

    private func option(_ r: BoardRow) -> some View {
        let g = game, to = model.city(r.leg.to)
        var notes: [String] = []
        if r.status == "cancelled" { notes.append("Cancelled") }
        if r.status == "delayed" { notes.append("Delayed \(fmtDur(Double(r.dep - r.leg.dep) / Double(MIN)))") }
        if r.lead.cost > 0 { notes.append("incl. \(money(r.lead.cost)) transfer") }
        if r.leg.berth { notes.append("berth included, no hotel") }
        if let p = r.tight { notes.append("\(Int(p * 100))% chance you make it; miss it and the fare is lost") }
        else if r.why == "late" { notes.append("Too late: you need \(fmtDur(Double(r.lead.min)))") }
        if r.why == "funds" { notes.append("Over budget") }
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(fmtTime(g.here.tz, r.dep)) → \(fmtTime(to.tz, r.arr))  \(r.leg.no) · \(r.leg.carrier)")
                    .font(.footnote.monospaced()).foregroundStyle(.white)
                if !notes.isEmpty { Text(notes.joined(separator: " · ")).font(.caption2.monospaced()).foregroundStyle(.gray) }
            }
            Spacer()
            Button(r.tight != nil ? "Run \(money(r.total))" : "Go \(money(r.total))") {
                Task { await model.go(r) }
            }
            .font(.footnote.monospaced().weight(.semibold))
            .buttonStyle(.borderedProminent)
            .tint(r.tight != nil ? Palette.delayed : Palette.amber)
            .foregroundStyle(.black)
            .disabled(!(r.bookable || r.tight != nil))
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .background(Color.black.opacity(0.35))
    }
}
