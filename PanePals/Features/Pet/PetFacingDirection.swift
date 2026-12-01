import CoreGraphics

enum PetFacingDirection: Equatable {
    case left
    case right

    var horizontalScale: CGFloat {
        switch self {
        case .left: return 1
        case .right: return -1
        }
    }
}
