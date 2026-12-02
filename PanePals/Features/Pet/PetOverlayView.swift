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
                    .offset(x: -10, y: isAnimating ? -3 : 2)

                CleaningMotionView(isAnimating: isAnimating)
                    .offset(x: -3, y: -5)
            }

        case .startled:
            ZStack {
                gecko
                    .padding(8)
                    .scaleEffect(isAnimating ? 0.94 : 1.08)
                    .offset(y: isAnimating ? 4 : -4)

                Capsule()
                    .fill(Color(red: 0.96, green: 0.35, blue: 0.34))
                    .frame(width: 11, height: 15)
                    .offset(y: 15)
                    .scaleEffect(isAnimating ? 0.85 : 1.15)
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
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.cyan.opacity(0.12))
                .frame(width: 50, height: 66)

            CleaningPawView()
                .offset(
                    x: isAnimating ? -6 : 6,
                    y: isAnimating ? -20 : 11
                )
                .rotationEffect(.degrees(isAnimating ? -12 : 9))

            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .stroke(Color.cyan.opacity(0.75), lineWidth: 2.5)
                    .frame(width: CGFloat(15 + index * 9))
                    .offset(
                        x: isAnimating ? -4 : 4,
                        y: CGFloat(-index * 7)
                    )
            }
        }
        .frame(width: 54, height: 72)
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
                .overlay {
                    Capsule()
                        .stroke(Color.green.opacity(0.35), lineWidth: 1)
                }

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
            Ellipse()
                .fill(Color(red: 0.61, green: 0.88, blue: 0.69))
                .frame(width: 72, height: 66)
                .offset(x: isPeeking ? 57 : 118, y: 2)

            Circle()
                .trim(from: 0.1, to: 0.78)
                .stroke(
                    Color(red: 0.61, green: 0.88, blue: 0.69),
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .frame(width: 48, height: 48)
                .offset(x: isPeeking ? 31 : 102, y: 27)

            HStack(spacing: 9) {
                eye
                eye
            }
            .offset(x: isPeeking ? 38 : 104, y: -10)
        }
        .clipped()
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
