import Foundation

@MainActor
protocol PetOverlayControlling: AnyObject {
    func show(
        attachedTo window: WindowSnapshot,
        state: PetState,
        movement: PetMovementStyle
    )
    func hide()
    func setSpeedMultiplier(_ multiplier: CGFloat)
}
