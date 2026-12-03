import SwiftUI

@main
struct PanePalsApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appState)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 720, height: 480)

        MenuBarExtra("PanePals", systemImage: "pawprint.fill") {
            MenuBarView(appState: appState)
        }

        Settings {
            SettingsView(appState: appState)
        }
    }
}
