import SwiftUI

struct ContentView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch appState.permissionState {
            case .authorized:
                homeContent

            case .unknown, .denied:
                AccessibilityPermissionView(
                    permissionState: appState.permissionState,
                    requestPermission: appState.requestAccessibilityPermission
                )
            }
        }
        .frame(minWidth: 480, minHeight: 320)
        .task {
            appState.refreshAccessibilityPermission()
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }

            appState.refreshAccessibilityPermission()
        }
    }
}

// MARK: - Subviews

private extension ContentView {
    var homeContent: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.90, green: 0.97, blue: 0.92), .white],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(alignment: .center, spacing: 14) {
                GeckoNeutralView()
                    .frame(width: 150, height: 130)

                Text("PanePals")
                    .font(.system(size: 32, weight: .semibold, design: .rounded))

                Text("A tiny friend for your windows")
                    .foregroundStyle(.secondary)

                ActiveWindowInfoView(state: appState.activeWindowState)
                    .frame(width: 360)
                    .padding(.top, 12)
            }
            .padding(48)
        }
    }
}

