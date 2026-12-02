import CoreGraphics

enum PetMovementStyle: Equatable {
    case immediate
    case gentle
    case crawling
    case fast

    var smoothingFactor: CGFloat {
        switch self {
        case .immediate: return 1
        case .gentle: return 0.06
        case .crawling: return 0.018
        case .fast: return 0.55
        }
    }
}
