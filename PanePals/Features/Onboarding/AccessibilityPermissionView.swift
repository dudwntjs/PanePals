import SwiftUI

struct AccessibilityPermissionView: View {
    let permissionState: PermissionState
    let requestPermission: () -> Void

    var body: some View {
        VStack(alignment: .center, spacing: 20) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 48, weight: .medium))
                .foregroundStyle(.mint)

            VStack(alignment: .center, spacing: 8) {
                Text("접근성 권한이 필요해요")
                    .font(.title2.bold())

                Text("PanePals가 창의 위치와 활성 상태를 확인하려면\n시스템 설정에서 접근성 권한을 허용해 주세요.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }

            if permissionState == .unknown {
                ProgressView()
                    .controlSize(.small)
            } else {
                Button {
                    requestPermission()
                } label: {
                    Text("접근성 권한 허용")
                        .frame(minWidth: 140)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .padding(48)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
