import SwiftUI

@main
struct PanePalsApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup("PanePals", id: "main") {
            ContentView()
                .environment(appState)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 720, height: 480)

        MenuBarExtra("PanePals", image: "MenuBarGecko") {
            MenuBarView(appState: appState)
        }
    }
}
