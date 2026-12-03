import SwiftUI

struct SettingsView: View {
    @Bindable var appState: AppState

    var body: some View {
        Form {
            Toggle("도마뱀 보이기", isOn: $appState.isPetEnabled)

            Picker("이동 속도", selection: $appState.petSpeed) {
                ForEach(PetSpeed.allCases) { speed in
                    Text(speed.title)
                        .tag(speed)
                }
            }
            .pickerStyle(.segmented)
        }
        .formStyle(.grouped)
        .frame(width: 360)
        .padding()
    }
}
