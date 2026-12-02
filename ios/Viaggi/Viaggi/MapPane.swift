// The map: cities on your list, the route travelled so far, and the plane,
// train or ferry crossing it during the time-lapse.
import SwiftUI
import MapKit
import ViaggiKit

struct MapPane: View {
    @Environment(AppModel.self) private var model
    @State private var camera: MapCameraPosition = .automatic

    var body: some View {
        let g = model.game!
        let _ = model.revision
        let wanted = Set(g.stampCities)
        let served = g.world.region.cities.filter { !(g.world.services[$0.id] ?? []).isEmpty }
        ZStack(alignment: .top) {
            Map(position: $camera) {
                ForEach(Array(g.path.enumerated()), id: \.offset) { _, step in
                    MapPolyline(coordinates: line(model.city(step.from), model.city(step.to)))
                        .stroke(step.mode == .air ? Palette.accent : step.mode == .rail ? Palette.go : .blue, lineWidth: 3)
                }
                ForEach(served) { c in
                    Annotation(c.name, coordinate: coord(c), anchor: .center) {
                        pin(c, wanted: wanted.contains(c.id), done: g.collected.contains(c.id),
                            home: c.id == g.challenge.home, here: c.id == g.city)
                    }
                    .annotationTitles(wanted.contains(c.id) || c.id == g.city || c.id == g.challenge.home ? .visible : .hidden)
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
            HUD()
        }
        .onChange(of: model.revision, initial: true) { frame(g) }
    }

    private func coord(_ c: City) -> CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: c.lat, longitude: c.lon) }
    private func line(_ a: City, _ b: City) -> [CLLocationCoordinate2D] {
        arc(a, b).map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) }
    }

    /// Fits the camera round where you are, home and the stamps still to collect.
    private func frame(_ g: Game) {
        let ids = Set([g.city, g.challenge.home] + g.stampCities.filter { !g.collected.contains($0) })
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

    var body: some View {
        let g = model.game!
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
