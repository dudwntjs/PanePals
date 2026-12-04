import SwiftUI

struct GeckoNeutralView: View {
    let direction: PetFacingDirection

    init(direction: PetFacingDirection = .left) {
        self.direction = direction
    }

    var body: some View {
        Image("GeckoNeutral")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .padding(12)
            .scaleEffect(x: direction.horizontalScale, y: 1)
            .accessibilityLabel("PanePals gecko")
    }
}
