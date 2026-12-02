import SwiftUI

struct PetOverlayView: View {
    let state: PetState
    let direction: PetFacingDirection

    @State private var isAnimating = false
    @State private var isPeeking = false

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)
            .onAppear {
                startAnimation()
            }
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .idle:
            gecko

        case .cleaning:
            ZStack(alignment: .bottomTrailing) {
                gecko
                    .rotationEffect(.degrees(isAnimating ? 3 : -3))
                    .offset(y: isAnimating ? -3 : 2)

                CleaningMotionView(isAnimating: isAnimating)
            }

        case .startled:
            ZStack(alignment: .topTrailing) {
                gecko
                    .scaleEffect(isAnimating ? 0.9 : 1.12)
                    .offset(y: isAnimating ? 5 : -7)

                Circle()
                    .fill(.red.opacity(0.75))
                    .frame(width: 10, height: 10)
                    .scaleEffect(isAnimating ? 0.6 : 1.25)
            }

        case .running:
            gecko
                .scaleEffect(x: isAnimating ? 1.08 : 0.9, y: isAnimating ? 0.9 : 1.05)
                .rotationEffect(.degrees(isAnimating ? 4 : -4))

        case .hiding:
            HiddenGeckoView(isPeeking: isPeeking)
        }
    }

    private var gecko: some View {
        GeckoNeutralView(direction: direction)
    }

    private func startAnimation() {
        switch state {
        case .cleaning:
            withAnimation(.easeInOut(duration: 0.45).repeatForever()) {
                isAnimating = true
            }

        case .startled:
            withAnimation(.spring(response: 0.18, dampingFraction: 0.45)) {
                isAnimating = true
            }

        case .running:
            withAnimation(.linear(duration: 0.12).repeatForever()) {
                isAnimating = true
            }

        case .hiding:
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))

                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                    isPeeking = true
                }
            }

        case .idle:
            break
        }
    }
}

private struct CleaningMotionView: View {
    let isAnimating: Bool

    var body: some View {
        ZStack {
            CleaningPawView()
                .offset(
                    x: isAnimating ? -5 : 5,
                    y: isAnimating ? -19 : 9
                )
                .rotationEffect(.degrees(isAnimating ? -12 : 9))

            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .stroke(.white.opacity(0.75), lineWidth: 2)
                    .frame(width: CGFloat(12 + index * 8))
                    .offset(
                        x: isAnimating ? -4 : 4,
                        y: CGFloat(-index * 7)
                    )
            }
        }
        .frame(width: 42, height: 56)
        .padding(.trailing, 4)
        .padding(.bottom, 4)
    }
}

private struct CleaningPawView: View {
    private let geckoGreen = Color(red: 0.61, green: 0.88, blue: 0.69)

    var body: some View {
        VStack(spacing: -2) {
            Capsule()
                .fill(geckoGreen)
                .frame(width: 13, height: 25)

            HStack(spacing: 1) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle()
                        .fill(geckoGreen)
                        .frame(width: 6, height: 6)
                }
            }
        }
        .shadow(color: .black.opacity(0.08), radius: 1, y: 1)
    }
}

private struct HiddenGeckoView: View {
    let isPeeking: Bool

    var body: some View {
        ZStack {
            Circle()
                .trim(from: 0.1, to: 0.78)
                .stroke(
                    Color(red: 0.61, green: 0.88, blue: 0.69),
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .frame(width: 48, height: 48)
                .offset(x: isPeeking ? 10 : 44, y: 15)

            HStack(spacing: 9) {
                eye
                eye
            }
            .offset(x: isPeeking ? -22 : 28, y: -12)
        }
    }

    private var eye: some View {
        Circle()
            .fill(Color.black.opacity(0.85))
            .frame(width: 13, height: 13)
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(.white)
                    .frame(width: 4, height: 4)
                    .padding(2)
            }
    }
}
