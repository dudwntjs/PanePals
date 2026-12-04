import SwiftUI

struct ActiveWindowInfoView: View {
    @Bindable var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("현재 활성 창")
                .font(.headline)

            windowContent

            Divider()

            Toggle("도마뱀 보이기", isOn: $appState.isPetEnabled)

            Picker("이동 속도", selection: $appState.petSpeed) {
                ForEach(PetSpeed.allCases) { speed in
                    Text(speed.title)
                        .tag(speed)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

// MARK: - Subviews

private extension ActiveWindowInfoView {
    @ViewBuilder
    var windowContent: some View {
        switch appState.activeWindowState {
        case .idle:
            StatusRow(title: "확인 중", color: .secondary)

        case .permissionRequired:
            StatusRow(title: "접근성 권한 없음", color: .orange)

        case .noActiveApplication:
            StatusRow(title: "활성 앱 없음", color: .secondary)

        case let .noFocusedWindow(application):
            VStack(alignment: .leading, spacing: 6) {
                StatusRow(title: "포커스된 창 없음", color: .secondary)
                Text(application.name)
                    .font(.subheadline)
            }

        case let .active(window):
            WindowSnapshotDetails(status: "활성", color: .green, window: window)

        case let .minimized(window):
            WindowSnapshotDetails(status: "최소화됨", color: .orange, window: window)

        case let .closed(application):
            VStack(alignment: .leading, spacing: 6) {
                StatusRow(title: "창 닫힘", color: .red)
                Text(application.name)
                    .font(.subheadline)
            }
        }
    }
}

private struct WindowSnapshotDetails: View {
    let status: String
    let color: Color
    let window: WindowSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            StatusRow(title: status, color: color)

            Text(window.application.name)
                .font(.subheadline.weight(.semibold))

            Text(window.title?.isEmpty == false ? window.title ?? "" : "제목 없음")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Text("창 ID: \(window.windowID.map { String($0) } ?? "-")")
                .font(.caption.monospacedDigit())

            Text(frameDescription)
                .font(.caption.monospacedDigit())
        }
    }

    private var frameDescription: String {
        let frame = window.frame

        return "x: \(Int(frame.minX))  y: \(Int(frame.minY))  "
            + "w: \(Int(frame.width))  h: \(Int(frame.height))"
    }
}

private struct StatusRow: View {
    let title: String
    let color: Color

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)

            Text(title)
                .font(.caption.weight(.medium))
        }
    }
}
