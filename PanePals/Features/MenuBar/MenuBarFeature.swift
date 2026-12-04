import AppKit
import SwiftUI

struct MenuBarView: View {
    @Bindable var appState: AppState
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Toggle("도마뱀 보이기", isOn: $appState.isPetEnabled)

        Picker("이동 속도", selection: $appState.petSpeed) {
            ForEach(PetSpeed.allCases) { speed in
                Text(speed.title)
                    .tag(speed)
            }
        }

        Divider()

        Button("설정 열기…") {
            showMainWindow()
        }

        Divider()

        Button("PanePals 종료") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private func showMainWindow() {
        let application = NSApplication.shared

        if let window = application.windows.first(where: isMainWindow) {
            window.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }

        application.activate(ignoringOtherApps: true)
    }

    private func isMainWindow(_ window: NSWindow) -> Bool {
        window.title == "PanePals"
            && window.styleMask.contains(.titled)
            && !(window is NSPanel)
    }
}
