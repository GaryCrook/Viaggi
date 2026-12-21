// The game screen. On wide screens (iPad, and the iPhone Duo opened sideways)
// the map and the board sit side by side like the pages of a book; on narrow
// screens (iPhone, and the Duo folded) the map sits above the board.
import SwiftUI
import ViaggiKit

struct GameView: View {
    @Environment(AppModel.self) private var model
    /// The journey on screen. Every view below is handed this rather than reading
    /// `model.game`, which becomes nil while they are still closing.
    let game: Game
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.verticalSizeClass) private var heightClass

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
                    let mapHeight = onHinge ? fullHeight / 2 - geo.safeAreaInsets.top : geo.size.height * (small ? 0.3 : 0.4)
                    VStack(spacing: 0) {
                        MapPane(game: game).frame(height: mapHeight)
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
}
