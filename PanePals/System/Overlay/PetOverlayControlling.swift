import Foundation

@MainActor
protocol PetOverlayControlling: AnyObject {
    func update(for state: ActiveWindowState, isEnabled: Bool)
    func hide()
}
