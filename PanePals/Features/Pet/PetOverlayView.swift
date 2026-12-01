import SwiftUI

struct PetOverlayView: View {
    private let mint = Color(red: 0.65, green: 0.90, blue: 0.72)

    var body: some View {
        ZStack {
            Circle()
                .fill(mint)
                .frame(width: 62, height: 48)

            HStack(alignment: .center, spacing: 13) {
                eye
                eye
            }
            .offset(y: -3)

            Circle()
                .trim(from: 0.05, to: 0.78)
                .stroke(mint, style: StrokeStyle(lineWidth: 11, lineCap: .round))
                .frame(width: 38, height: 38)
                .rotationEffect(.degrees(-30))
                .offset(x: 34, y: -23)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
    }

    private var eye: some View {
        Circle()
            .fill(.black.opacity(0.82))
            .frame(width: 11, height: 11)
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(.white)
                    .frame(width: 3, height: 3)
                    .padding(2)
            }
    }
}
