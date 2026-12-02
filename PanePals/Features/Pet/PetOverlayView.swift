import SwiftUI

struct PetOverlayView: View {
    let state: PetState
    let direction: PetFacingDirection
    let isMoving: Bool

    @State private var isAnimating = false
    @State private var isVisible = false

    var body: some View {
        Image(assetName)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .padding(2)
            .scaleEffect(x: direction.horizontalScale, y: 1)
            .scaleEffect(animationScale)
            .offset(y: animationOffset)
            .opacity(state == .hiding ? (isVisible ? 1 : 0) : 1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)
            .onAppear {
                startAnimation()
            }
    }
}

private extension PetOverlayView {
    var assetName: String {
        switch state {
        case .idle:
            return isMoving ? "GeckoCrawling" : "GeckoIdle"

        case .cleaning:
            return "GeckoCleaning"

        case .startled:
            return "GeckoStartled"

        case .running:
            return "GeckoRunning"

        case .hiding:
            return "GeckoHiding"
        }
    }

    var animationScale: CGFloat {
        switch state {
        case .startled:
            return isAnimating ? 0.96 : 1.05

        case .running:
            return isAnimating ? 1.03 : 0.98

        case .idle,
             .cleaning,
             .hiding:
            return 1
        }
    }

    var animationOffset: CGFloat {
        switch state {
        case .idle where isMoving,
             .cleaning,
             .running:
            return isAnimating ? -2 : 2

        case .idle,
             .startled,
             .hiding:
            return 0
        }
    }

    func startAnimation() {
        switch state {
        case .idle where isMoving:
            withAnimation(.easeInOut(duration: 0.35).repeatForever()) {
                isAnimating = true
            }

        case .cleaning:
            withAnimation(.easeInOut(duration: 0.45).repeatForever()) {
                isAnimating = true
            }

        case .startled:
            withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) {
                isAnimating = true
            }

        case .running:
            withAnimation(.linear(duration: 0.12).repeatForever()) {
                isAnimating = true
            }

        case .hiding:
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))

                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                    isVisible = true
                }
            }

        case .idle:
            break
        }
    }
}
