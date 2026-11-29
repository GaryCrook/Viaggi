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
    var notes: [String] = []

    struct Travel { let from: City; let to: City; let mode: Mode; var progress: Double; var clock: Millis }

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
        revision += 1
    }

    func leave() {
        game = nil; world = nil; sheet = nil; travelling = nil; notes = []
        revision += 1
    }

    // MARK: Moves

    func afterMove(_ newNotes: [String] = [], show: Sheet? = nil) {
        guard let g = game else { return }
        if g.stranded { g.over = .broke }
        notes = newNotes
        openDestination = nil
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
