import SwiftUI

struct PetOverlayView: View {
    let state: PetState
    let direction: PetFacingDirection
    let isMoving: Bool

    @State private var isAnimating = false
    @State private var isVisible = false

    var body: some View {
        sprite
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
    @ViewBuilder
    var sprite: some View {
        if state == .crawling || (state == .idle && isMoving) {
            SpriteFrameAnimationView(
                frameNames: [
                    "GeckoCrawling",
                    "GeckoCrawling2",
                    "GeckoCrawling3",
                    "GeckoCrawling4"
                ],
                frameInterval: 0.16
            )
        } else if state == .running {
            SpriteFrameAnimationView(
                frameNames: [
                    "GeckoRunning",
                    "GeckoRunning2",
                    "GeckoRunning3",
                    "GeckoRunning4"
                ],
                frameInterval: 0.09
            )
        } else {
            Image(assetName)
                .resizable()
                .interpolation(.high)
        }
    }

    var assetName: String {
        switch state {
        case .idle:
            return "GeckoIdle"

        case .crawling:
            return "GeckoCrawling"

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

        case .idle,
             .crawling,
             .running,
             .hiding:
            return 1
        }
    }

    var animationOffset: CGFloat {
        switch state {
        case .idle where isMoving,
             .crawling:
            return isAnimating ? -2 : 2

        case .idle,
             .startled,
             .running,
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

        case .crawling:
            withAnimation(.easeInOut(duration: 0.45).repeatForever()) {
                isAnimating = true
            }

        case .startled:
            withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) {
                isAnimating = true
            }

        case .hiding:
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))

                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                    isVisible = true
                }
            }

        case .idle,
             .running:
            break
        }
    }
}

private struct SpriteFrameAnimationView: View {
    let frameNames: [String]
    let frameInterval: TimeInterval

    var body: some View {
        TimelineView(.periodic(from: .now, by: frameInterval)) { context in
            Image(frameName(at: context.date))
                .resizable()
                .interpolation(.high)
        }
    }

    private func frameName(at date: Date) -> String {
        let frame = Int(date.timeIntervalSinceReferenceDate / frameInterval)
        return frameNames[frame % frameNames.count]
    }
}
