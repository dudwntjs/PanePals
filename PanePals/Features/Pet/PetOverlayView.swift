import SwiftUI

struct PetOverlayView: View {
    let state: PetState
    let direction: PetFacingDirection
    let isMoving: Bool
    let rotationDegrees: Double

    @State private var isAnimating = false

    var body: some View {
        sprite
            .scaledToFit()
            .padding(2)
            .scaleEffect(x: direction.horizontalScale, y: 1)
            .rotationEffect(.degrees(rotationDegrees))
            .scaleEffect(animationScale)
            .offset(y: animationOffset)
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
        }
    }

    var animationScale: CGFloat {
        switch state {
        case .startled:
            return isAnimating ? 0.96 : 1.05

        case .idle,
             .crawling:
            return 1
        }
    }

    var animationOffset: CGFloat {
        switch state {
        case .idle where isMoving,
             .crawling:
            return isAnimating ? -2 : 2

        case .idle,
             .startled:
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

        case .idle:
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
