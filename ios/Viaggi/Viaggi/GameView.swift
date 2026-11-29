// The game screen. On wide screens (iPad, and the iPhone Duo opened sideways)
// the map and the board sit side by side like the pages of a book; on narrow
// screens (iPhone, and the Duo folded) the map sits above the board.
import SwiftUI
import ViaggiKit

struct GameView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.horizontalSizeClass) private var widthClass

    var body: some View {
        @Bindable var model = model
        GeometryReader { geo in
            let wide = widthClass == .regular && geo.size.width > geo.size.height * 1.1
            Group {
                if wide {
                    HStack(spacing: 0) {
                        MapPane()
                        PanelPane().frame(width: min(480, geo.size.width * 0.5))
                    }
                } else {
                    VStack(spacing: 0) {
                        MapPane().frame(height: geo.size.height * 0.4)
                        PanelPane()
                    }
                }
            }
        }
        .background(Palette.paper)
        .sheet(item: $model.sheet) { sheet in
            SheetView(sheet: sheet)
                .presentationDetents([.medium, .large])
                .interactiveDismissDisabled(sheet == .night || sheet == .end)
        }
    }
}
