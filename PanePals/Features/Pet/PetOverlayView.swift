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
            CrawlingAnimationView()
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

        case .running:
            return isAnimating ? 1.03 : 0.98

        case .idle,
             .crawling,
             .hiding:
            return 1
        }
    }

    var animationOffset: CGFloat {
        switch state {
        case .idle where isMoving,
             .crawling,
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

        case .crawling:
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

private struct CrawlingAnimationView: View {
    private let frameNames = [
        "GeckoCrawling",
        "GeckoCrawling2",
        "GeckoCrawling3",
        "GeckoCrawling4"
    ]

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.16)) { context in
            Image(frameName(at: context.date))
                .resizable()
                .interpolation(.high)
        }
    }

    private func frameName(at date: Date) -> String {
        let frame = Int(date.timeIntervalSinceReferenceDate / 0.16)
        return frameNames[frame % frameNames.count]
    }
}
