import SwiftUI

struct GeckoNeutralView: View {
    var body: some View {
        Image("GeckoNeutral")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .padding(6)
            .accessibilityLabel("PanePals gecko")
    }
}
