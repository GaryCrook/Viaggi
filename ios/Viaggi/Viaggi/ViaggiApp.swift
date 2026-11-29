// Viaggi: The Great Race. The native app for iPad and iPhone (including the
// iPhone Duo's two screens). The game rules come from ViaggiKit, the Swift port
// of the web prototype's engine, so both versions play identically.
import SwiftUI

@main
struct ViaggiApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Group {
            if model.game != nil {
                GameView()
            } else {
                HomeView()
            }
        }
        .tint(Palette.accent)
    }
}
