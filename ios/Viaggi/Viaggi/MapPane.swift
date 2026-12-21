// The map: cities on your list, the route travelled so far, and the plane,
// train or ferry crossing it during the time-lapse. Tapping a city draws its
// direct routes; tapping it again clears them.
import SwiftUI
import MapKit
import ViaggiKit

struct MapPane: View {
    @Environment(AppModel.self) private var model
    let game: Game
    @State private var camera: MapCameraPosition = .automatic

    init(game: Game) { self.game = game }

    var body: some View {
        let g = game
        let _ = model.revision
        let wanted = Set(g.stampCities)
        let served = g.world.region.cities.filter { !(g.world.services[$0.id] ?? []).isEmpty }
        let routes = model.routeMap(g)
        let hub = routes?.hub.id
        let reached = Dictionary(uniqueKeysWithValues: (routes?.spokes ?? []).map { ($0.to, $0) })
        ZStack(alignment: .top) {
            Map(position: $camera) {
                if let routes {
                    ForEach(routes.spokes) { s in
                        MapPolyline(coordinates: line(routes.hub, model.city(s.to)))
                            .stroke(routeColour(s), style: routeStyle(s.chance))
                    }
                }
                ForEach(Array(g.path.enumerated()), id: \.offset) { _, step in
                    MapPolyline(coordinates: line(model.city(step.from), model.city(step.to)))
                        .stroke(step.mode == .air ? Palette.accent : step.mode == .rail ? Palette.go : .blue, lineWidth: 3)
                }
                ForEach(served) { c in
                    let key = wanted.contains(c.id) || c.id == g.city || c.id == g.challenge.home
                    let onRoute = c.id == hub || reached[c.id] != nil
                    // Airport codes keep a busy route map readable; cities on your list keep their names.
                    let short = !key && c.id != hub && g.world.modes.contains(.air)
                    let name = short ? c.apt : c.name
                    let label = reached[c.id].map { "\(name) \(nextTime($0, routes))" } ?? name
                    Annotation(label, coordinate: coord(c), anchor: .center) {
                        Button { model.tapCity(c.id) } label: {
                            pin(c, wanted: wanted.contains(c.id), done: g.collected.contains(c.id),
                                home: c.id == g.challenge.home, here: c.id == g.city)
                                .frame(minWidth: 30, minHeight: 30)  // small dots still need a finger-sized target
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .opacity(hub == nil || onRoute ? 1 : 0.35)
                        .accessibilityLabel(reached[c.id].map { "\(c.name), \($0.chance.rawValue), next at \(nextTime($0, routes))" } ?? c.name)
                        .accessibilityHint(c.id == hub ? "Clears the route map" : "Shows direct routes")
                    }
                    .annotationTitles(key || onRoute ? .visible : .hidden)
                }
                if let t = model.travelling {
                    let pts = arc(t.from, t.to, points: 60)
                    let p = pts[min(pts.count - 1, Int(t.progress * Double(pts.count - 1)))]
                    Annotation("", coordinate: CLLocationCoordinate2D(latitude: p.lat, longitude: p.lon)) {
                        Text(t.mode == .air ? "✈️" : t.mode == .rail ? "🚆" : "⛴️").font(.title)
                    }
                }
            }
            .mapStyle(.standard(pointsOfInterest: .excludingAll))
            VStack(spacing: 0) {
                HUD(game: game)
                if let routes { caption(routes, isHere: hub == g.city, byAir: g.world.modes.contains(.air)) }
            }
        }
        .onChange(of: model.revision, initial: true) { frame(g) }
        .onChange(of: model.routeCity) { frame(g) }
    }

    /// Coloured by mode if you can still go today; grey if you would have to wait until the next day.
    private func routeColour(_ s: AppModel.Spoke) -> Color {
        if s.chance == .nextDay { return .gray.opacity(0.7) }
        return (s.mode == .air ? Color.orange : s.mode == .rail ? Palette.go : .blue).opacity(0.85)
    }

    /// The more departures left today, the bolder the line.
    private func routeStyle(_ chance: AppModel.Chance) -> StrokeStyle {
        switch chance {
        case .plenty: StrokeStyle(lineWidth: 5, lineCap: .round)
        case .two: StrokeStyle(lineWidth: 3, lineCap: .round)
        case .last: StrokeStyle(lineWidth: 2, dash: [7, 5])
        case .nextDay: StrokeStyle(lineWidth: 1.5, dash: [2, 5])
        }
    }

    /// The next departure in the tapped city's local time, with the day if it is not today.
    private func nextTime(_ s: AppModel.Spoke, _ routes: AppModel.RouteMap?) -> String {
        guard let tz = routes?.hub.tz else { return "" }
        let time = fmtTime(tz, s.next)
        return s.left > 0 ? time : "\(fmtDay(tz, s.next).prefix(3)) \(time)"
    }

    /// What each line style means, showing only the ones on the map.
    private func routeKey(_ spokes: [AppModel.Spoke], byAir: Bool) -> some View {
        let shown = Set(spokes.map(\.chance))
        return HStack(spacing: 10) {
            ForEach(AppModel.Chance.allCases.filter { shown.contains($0) }) { chance in
                HStack(spacing: 4) {
                    Path { p in p.move(to: CGPoint(x: 0, y: 5)); p.addLine(to: CGPoint(x: 22, y: 5)) }
                        .stroke(chance == .nextDay ? Color.gray : byAir ? Color.orange : Palette.ink2, style: routeStyle(chance))
                        .frame(width: 22, height: 10)
                    Text(chance.rawValue).font(.caption2).foregroundStyle(Palette.ink2).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
        }
    }

    /// Says whose routes are showing and how many places you can go on to, with a button to clear them.
    private func caption(_ routes: AppModel.RouteMap, isHere: Bool, byAir: Bool) -> some View {
        let c = routes.hub, today = routes.spokes.filter { $0.left > 0 }.count, later = routes.spokes.count - today
        let when = isHere ? "" : routes.arrive.map { " if you arrive \(fmtDay(c.tz, $0).prefix(3)) \(fmtTime(c.tz, $0))" } ?? " (no direct way there today)"
        let sameDay = routes.arrive == nil ? "today" : "that day"
        let places = routes.spokes.isEmpty ? "nothing in time"
            : later == 0 ? "\(today) \(sameDay)" : today == 0 ? "none \(sameDay), \(later) the next day"
            : "\(today) \(sameDay), \(later) more the next"
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(c.emoji) From \(c.name)\(when): \(places)")
                    .font(.footnote.weight(.semibold)).foregroundStyle(Palette.ink).lineLimit(2).minimumScaleFactor(0.7)
                routeKey(routes.spokes, byAir: byAir)
            }
            .padding(.vertical, 6)
            Spacer(minLength: 0)
            Button { model.routeCity = nil } label: {
                Image(systemName: "xmark").frame(width: 32, height: 32).contentShape(Rectangle())
            }
            .buttonStyle(.plain).foregroundStyle(Palette.ink2).accessibilityLabel("Close route map")
        }
        .padding(.leading, 12)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Palette.line))
        .padding(.horizontal, 10)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func coord(_ c: City) -> CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: c.lat, longitude: c.lon) }
    private func line(_ a: City, _ b: City) -> [CLLocationCoordinate2D] {
        arc(a, b).map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) }
    }

    /// Fits the camera round the route map if one is showing, otherwise round where
    /// you are, home and the stamps still to collect.
    private func frame(_ g: Game) {
        let ids: Set<String>
        if let routes = model.routeMap(g) { ids = Set([routes.hub.id] + routes.spokes.map(\.to)) }
        else { ids = Set([g.city, g.challenge.home] + g.stampCities.filter { !g.collected.contains($0) }) }
        let cs = ids.map { model.city($0) }
        let lats = cs.map(\.lat), lons = cs.map(\.lon)
        let center = CLLocationCoordinate2D(latitude: (lats.min()! + lats.max()!) / 2, longitude: (lons.min()! + lons.max()!) / 2)
        let span = MKCoordinateSpan(latitudeDelta: max(4, (lats.max()! - lats.min()!) * 1.5), longitudeDelta: max(6, (lons.max()! - lons.min()!) * 1.5))
        withAnimation { camera = .region(MKCoordinateRegion(center: center, span: span)) }
    }

    @ViewBuilder
    private func pin(_ c: City, wanted: Bool, done: Bool, home: Bool, here: Bool) -> some View {
        if wanted || home {
            Text(home ? "🏠" : c.emoji)
                .font(.system(size: 15))
                .frame(width: 30, height: 30)
                .background(done ? Palette.go.opacity(0.15) : .white, in: Circle())
                .overlay(Circle().stroke(home ? Palette.ink : done ? Palette.go : Palette.accent, lineWidth: 2.5))
                .overlay(Circle().stroke(Palette.ink, lineWidth: here ? 3 : 0).padding(-5))
                .shadow(radius: 2)
        } else {
            Circle().fill(here ? Palette.ink : Palette.ink2.opacity(0.7))
                .frame(width: here ? 12 : 8, height: here ? 12 : 8)
                .overlay(Circle().stroke(.white, lineWidth: 1.5))
        }
    }
}

/// Time left, money left and stamps, over the top of the map.
struct HUD: View {
    @Environment(AppModel.self) private var model
    let game: Game

    var body: some View {
        let g = game
        let _ = model.revision
        let clock = model.travelling?.clock ?? g.clock
        let left = Double(g.deadline - clock) / Double(MIN)
        HStack(spacing: 8) {
            pill("TIME LEFT", fmtDur(left), warn: left < 8 * 60)
            pill("BUDGET LEFT", money(g.remaining), warn: Double(g.remaining) < Double(g.challenge.budget) * 0.15)
            pill("STAMPS", "\(g.challenge.targets.filter(g.collected.contains).count)/\(g.challenge.targets.count)")
            Spacer(minLength: 4)
            ViewThatFits(in: .horizontal) {
                menuButton(Label("Menu", systemImage: "line.3.horizontal"))
                menuButton(Image(systemName: "line.3.horizontal").accessibilityLabel("Menu"))
            }
        }
        .padding(10)
        // The bar sits over the map, so it stops growing at very large text sizes,
        // which keeps the figures whole and on screen.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private func menuButton(_ label: some View) -> some View {
        Button { model.sheet = .menu } label: { label.font(.subheadline.weight(.semibold)).lineLimit(1) }
            .buttonStyle(.bordered).background(Palette.card, in: Capsule()).fixedSize()
            .accessibilityShowsLargeContentViewer { Label("Menu", systemImage: "line.3.horizontal") }
    }

    private func pill(_ label: String, _ value: String, warn: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 9, weight: .semibold)).foregroundStyle(Palette.ink2)
                .lineLimit(1).minimumScaleFactor(0.6)
            // Shrink rather than wrap or run off the screen (narrow phones, large text sizes).
            Text(value).font(.system(.subheadline, design: .monospaced).weight(.semibold)).foregroundStyle(warn ? Palette.accent : Palette.ink)
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 10))
        // The bar's text size is capped, so a long press shows the figure enlarged.
        .accessibilityShowsLargeContentViewer { Text("\(label.capitalized): \(value)") }
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Palette.line))
    }
}
