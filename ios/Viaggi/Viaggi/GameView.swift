// The game screen. On wide screens (iPad, and the iPhone Duo opened sideways)
// the map and the board sit side by side like the pages of a book; on narrow
// screens (iPhone, and the Duo folded) the map sits above the board, with a
// handle between them to share out the space.
import SwiftUI
import ViaggiKit

struct GameView: View {
    @Environment(AppModel.self) private var model
    /// The journey on screen. Every view below is handed this rather than reading
    /// `model.game`, which becomes nil while they are still closing.
    let game: Game
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.verticalSizeClass) private var heightClass
    /// The map's share of the height, as last dragged; 0 means the usual size. The open Duo
    /// has its own, so resizing it folded does not move the split off the hinge.
    @AppStorage("mapShare") private var mapShare = 0.0
    @AppStorage("mapShareHinge") private var mapShareHinge = 0.0
    /// Map height while the handle is being dragged, and when the drag began.
    @State private var liveHeight: CGFloat?
    @State private var dragStart: CGFloat?

    init(game: Game) { self.game = game }

    var body: some View {
        @Bindable var model = model
        GeometryReader { geo in
            let wide = widthClass == .regular && geo.size.width > geo.size.height * 1.1
            Group {
                if wide {
                    // Book layout. On a Duo-sized screen the split sits exactly on the hinge
                    // (the middle of the whole screen, side strips included), so nothing lies
                    // across the fold. Larger screens (iPad) keep a 480-point board.
                    let full = geo.size.width + geo.safeAreaInsets.leading + geo.safeAreaInsets.trailing
                    let mapWidth = full < 1100 ? full / 2 - geo.safeAreaInsets.leading : geo.size.width - 480
                    HStack(spacing: 0) {
                        MapPane(game: game).frame(width: mapWidth)
                        PanelPane(game: game)
                    }
                } else {
                    // Small upright screens (the Duo folded, smaller iPhones) give the board more
                    // room. Phones held sideways (compact height) keep the normal layout.
                    let small = geo.size.height < 760 && heightClass != .compact
                    // The open Duo turned upright (about 669 x 951 points) has its hinge across
                    // the middle: split there. Only that shape matches, not iPad Split View or
                    // Stage Manager windows, which are wider or taller.
                    let fullHeight = geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom
                    let fullWidth = geo.size.width + geo.safeAreaInsets.leading + geo.safeAreaInsets.trailing
                    let onHinge = widthClass == .regular && fullWidth < 720 && fullHeight > 900 && fullHeight < 1000
                    let usual = onHinge ? fullHeight / 2 - geo.safeAreaInsets.top : geo.size.height * (small ? 0.3 : 0.4)
                    let share = onHinge ? mapShareHinge : mapShare
                    let mapHeight = fit(liveHeight ?? (share > 0 ? geo.size.height * share : usual), in: geo.size.height)
                    VStack(spacing: 0) {
                        MapPane(game: game).frame(height: mapHeight)
                        MapHandle()
                            .gesture(DragGesture(minimumDistance: 2, coordinateSpace: .global)
                                .onChanged { drag in
                                    let from = dragStart ?? mapHeight
                                    dragStart = from
                                    liveHeight = fit(from + drag.translation.height, in: geo.size.height)
                                }
                                .onEnded { _ in
                                    if let h = liveHeight { save(h / geo.size.height, onHinge: onHinge) }
                                    liveHeight = nil; dragStart = nil
                                })
                            .onTapGesture(count: 2) { save(0, onHinge: onHinge) }
                            .accessibilityAdjustableAction { direction in
                                let step: CGFloat = direction == .increment ? 40 : -40
                                save(fit(mapHeight + step, in: geo.size.height) / geo.size.height, onHinge: onHinge)
                            }
                        PanelPane(game: game, compact: small)
                    }
                }
            }
        }
        .background(Palette.paper)
        .sheet(item: $model.sheet) { sheet in
            SheetView(sheet: sheet, game: game)
                .presentationDetents([.medium, .large])
                .interactiveDismissDisabled(sheet == .night || sheet == .end)
        }
    }

    /// Keeps the map big enough for its bar and leaves room for the board.
    private func fit(_ height: CGFloat, in total: CGFloat) -> CGFloat {
        let least: CGFloat = 120
        return min(max(height, least), max(least, total - 220))
    }

    private func save(_ share: CGFloat, onHinge: Bool) {
        if onHinge { mapShareHinge = Double(share) } else { mapShare = Double(share) }
    }
}

/// The bar between the map and the board: drag to resize, double-tap for the usual size.
struct MapHandle: View {
    var body: some View {
        Capsule().fill(Palette.ink2.opacity(0.5)).frame(width: 44, height: 5)
            .frame(maxWidth: .infinity).frame(height: 24)
            .background(Palette.paper)
            .contentShape(Rectangle())
            .accessibilityElement()
            .accessibilityLabel("Map size")
    }
}
