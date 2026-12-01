import SwiftUI

struct PetOverlayView: View {
    var body: some View {
        GeckoNeutralView()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
    }
}
