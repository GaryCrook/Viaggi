// The app's state: the data, the journey being played and what is on screen.
import SwiftUI
import ViaggiKit

/// Pop-up screens shown over the game.
enum Sheet: Identifiable, Equatable {
    case stamp(String), night, missed(String), left(String), end, menu
    var id: String {
        switch self {
        case .stamp(let c): "stamp-\(c)"
        case .night: "night"
        case .missed(let n): "missed-\(n)"
        case .left(let c): "left-\(c)"
        case .end: "end"
        case .menu: "menu"
        }
    }
}

@Observable
final class AppModel {
    let region: Region
    let journeys: [Challenge]
    let training: Challenge
    let postcards: [String: String]

    var game: Game?
    var world: World?
    /// Bumped after every move so views re-read the game.
    var revision = 0
    var sheet: Sheet?
    var openDestination: String?
    var travelling: Travel?
    /// The city whose direct routes are drawn on the map, or nil when the route map is clear.
    var routeCity: String?
    var notes: [String] = []

    struct Travel { let from: City; let to: City; let mode: Mode; var progress: Double; var clock: Millis }

    /// One line of the route map: a place you can reach direct on this leg, how many
    /// departures you can still catch today (none means the next day), and when the next one leaves.
    struct Spoke: Identifiable {
        let to: String; let mode: Mode; let left: Int; let next: Millis
        var id: String { to }
        var chance: Chance { left >= 3 ? .plenty : left == 2 ? .two : left == 1 ? .last : .nextDay }
    }

    /// How many departures are left today, best first.
    enum Chance: String, CaseIterable, Identifiable {
        case plenty = "3+ left", two = "2 left", last = "last one", nextDay = "next day"
        var id: String { rawValue }
    }

    struct RouteMap {
        let hub: City
        /// When the next direct departure would get you there; nil if you are there now or nothing direct is left today.
        let arrive: Millis?
        let spokes: [Spoke]
    }

    init() {
        region = try! GameData.europe()
        let file = try! GameData.challenges()
        training = file.training
        postcards = (try? GameData.postcards()) ?? [:]
        let now = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        let daily = dailyChallenge(world: World(region: region), year: now.year!, month: now.month!, day: now.day!)
        journeys = [daily] + file.challenges
    }

    func city(_ id: String) -> City { world?.cities[id] ?? region.cities.first { $0.id == id }! }

    // MARK: Route map

    /// Tapping a city shows its routes; tapping it again clears them.
    func tapCity(_ id: String) {
        guard travelling == nil, sheet == nil else { return }
        routeCity = routeCity == id ? nil : id
    }

    /// Where the tapped city can take you on this leg: departures you could still catch
    /// that day or the next, and that land before the journey's deadline.
    /// In your own city that means from now; in another city, from the earliest you could get there direct.
    func routeMap(_ g: Game) -> RouteMap? {
        guard let id = routeCity, let hub = g.world.cities[id] else { return nil }
        let board = g.board(), isHere = id == g.city
        var ready = g.clock, place = g.place, port = g.port, arrive: Millis? = nil
        if !isHere {
            place = g.world.modes.contains(.air) ? .airport : .city
            port = nil
            // A diversion counts only once it has been announced, so the map gives nothing away.
            let ways = board.filter { $0.bookable && $0.leg.to == id && !($0.known && $0.divertTo != nil) }
            func arrival(_ r: BoardRow) -> Millis { r.divertTo == nil ? r.arr : r.leg.arr }
            if let first = ways.min(by: { arrival($0) < arrival($1) }) {
                arrive = arrival(first)
                ready = arrival(first)
                place = first.leg.mode == .air ? .airport : first.leg.mode == .rail ? .city : .port
                port = first.leg.mode == .ferry ? first.leg.portTo : nil
            }
        }
        // Departures you would have to run for still count, as they do on the board.
        let runs = isHere ? Set(board.filter { $0.tight != nil }.map(\.id)) : []
        var left: [String: Int] = [:], next: [String: (at: Millis, mode: Mode)] = [:]
        // Today and tomorrow; further ahead only if neither has anything.
        for day in 0..<8 where day < 2 || next.isEmpty {
            for leg in g.world.departuresOn(id, ready + day * 24 * HOUR) {
                let st = legStatus(g.events, leg, world: g.world, seed: g.seed, now: g.clock)
                if st.status == "cancelled" || (st.known && st.divertTo != nil) { continue }
                let lead = Game.lead(hub, place, leg, port)
                if st.dep < ready + lead.min * MIN && !runs.contains(leg.id) { continue }
                // Too late to be any use: it would land after the journey is over.
                if (st.divertTo == nil ? st.arr : leg.arr) > g.deadline { continue }
                if day == 0 { left[leg.to, default: 0] += 1 }
                // Delays can change the order within a day, so keep the earliest.
                if next[leg.to].map({ st.dep < $0.at }) ?? true { next[leg.to] = (st.dep, leg.mode) }
            }
        }
        // Fewest first, so the best-served lines are drawn on top.
        let spokes = next.map { Spoke(to: $0.key, mode: $0.value.mode, left: left[$0.key] ?? 0, next: $0.value.at) }
            .sorted { ($0.left, $0.to) < ($1.left, $1.to) }
        return RouteMap(hub: hub, arrive: arrive, spokes: spokes)
    }

    // MARK: Starting and leaving

    func start(_ challenge: Challenge) {
        let w = World(region: region, challenge: challenge)
        world = w
        let g = Game(world: w, challenge: challenge, seed: challenge.seed ?? String(Int(Date().timeIntervalSince1970)))
        g.tickets = []
        game = g
        notes = ["\(fmtDay(g.here.tz, g.clock)), 08:00. \(challenge.targets.count) stamps, \(challenge.hours) hours, \(money(challenge.budget)). Go!"]
        sheet = nil
        openDestination = nil
        routeCity = nil
        revision += 1
    }

    func leave() {
        game = nil; world = nil; sheet = nil; travelling = nil; routeCity = nil; notes = []
        revision += 1
    }

    // MARK: Moves

    func afterMove(_ newNotes: [String] = [], show: Sheet? = nil) {
        guard let g = game else { return }
        if g.stranded { g.over = .broke }
        notes = newNotes
        openDestination = nil
        routeCity = nil
        if g.over != nil { sheet = .end }
        else if let s = show { sheet = s }
        // Arriving late with a stamp to collect: get it before the hotel takes over.
        else if g.isNight && g.visitPlan().why != nil { sheet = .night }
        else { sheet = nil }
        revision += 1
    }

    func stamp() {
        guard let g = game, g.visitPlan().why == nil else { return }
        let id = g.city
        afterMove(g.visit(), show: .stamp(id))
    }

    func sleep() {
        guard let g = game else { return }
        let name = g.here.name
        g.sleep()
        afterMove(g.over == nil ? ["Good morning from \(name). It is 06:00."] : [])
    }

    @MainActor
    func go(_ row: BoardRow) async {
        guard let g = game, travelling == nil, row.bookable || row.tight != nil else { return }
        if !g.runSucceeds(row) {
            let result = g.book(row)
            afterMove([], show: .missed("\(row.leg.no)|\(result.lost)"))
            return
        }
        let from = g.here, to = city(row.divertTo ?? row.leg.to)
        // A short time-lapse of the journey: the plane or train crosses the map and the clock spins.
        let steps = 40, seconds = min(3.5, 1.0 + Double(row.leg.durMin) / 120)
        routeCity = nil
        travelling = Travel(from: from, to: to, mode: row.leg.mode, progress: 0, clock: g.clock)
        for i in 1...steps {
            try? await Task.sleep(for: .seconds(seconds / Double(steps)))
            let f = Double(i) / Double(steps), eased = f < 0.5 ? 2 * f * f : 1 - pow(-2 * f + 2, 2) / 2
            travelling?.progress = eased
            travelling?.clock = row.dep + Int(Double(row.arr - row.dep) * eased)
        }
        travelling = nil
        let result = g.book(row)
        let gentle = ["Easy", "Guided"].contains(g.challenge.level)
        afterMove(result.notes, show: result.skipped.map { gentle ? nil : Sheet.left($0) } ?? nil)
    }
}
