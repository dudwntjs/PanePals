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
                GeckoPlaceholder()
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

private struct GeckoPlaceholder: View {
    private let mint = Color(red: 0.65, green: 0.90, blue: 0.72)

    var body: some View {
        ZStack {
            Circle()
                .fill(mint)
                .frame(width: 112, height: 88)

            HStack(spacing: 24) {
                eye
                eye
            }
            .offset(y: -6)

            Circle()
                .trim(from: 0.05, to: 0.78)
                .stroke(mint, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                .frame(width: 62, height: 62)
                .rotationEffect(.degrees(-30))
                .offset(x: 62, y: -43)
        }
        .accessibilityLabel("PanePals gecko")
    }

    private var eye: some View {
        Circle()
            .fill(.black.opacity(0.82))
            .frame(width: 19, height: 19)
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(.white)
                    .frame(width: 6, height: 6)
                    .padding(3)
            }
    }
}

