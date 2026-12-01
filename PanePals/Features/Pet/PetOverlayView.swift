import SwiftUI

struct PetOverlayView: View {
    let direction: PetFacingDirection

    var body: some View {
        GeckoNeutralView(direction: direction)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)
    }
}
