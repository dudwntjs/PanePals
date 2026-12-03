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
            openWindow(id: "main")
            NSApplication.shared.activate(ignoringOtherApps: true)
        }

        Divider()

        Button("PanePals 종료") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
