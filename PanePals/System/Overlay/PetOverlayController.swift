import AppKit

@MainActor
final class PetOverlayController: PetOverlayControlling {
    private let panelSize = NSSize(width: 96, height: 80)
    private let edgeInset: CGFloat = 12
    private lazy var panel = PetPanel(contentSize: panelSize)
    private var lastWindowIdentity: WindowIdentity?
    private var lastWindowMidX: CGFloat?
    private var facingDirection: PetFacingDirection = .left

    func update(for state: ActiveWindowState, isEnabled: Bool) {
        guard isEnabled else {
            hide()
            return
        }

        switch state {
        case let .active(window):
            show(attachedTo: window)

        case .minimized:
            hide()

        case .idle,
             .permissionRequired,
             .noActiveApplication,
             .noFocusedWindow,
             .closed:
            resetMovementTracking()
            hide()
        }
    }

    func hide() {
        panel.stopMoving()
        panel.orderOut(nil)
    }
}

// MARK: - Positioning

private extension PetOverlayController {
    func show(attachedTo window: WindowSnapshot) {
        let identity = WindowIdentity(window: window)
        let shouldAnimate = panel.isVisible && identity == lastWindowIdentity

        updateFacingDirection(for: window)

        guard let origin = overlayOrigin(for: window.frame) else {
            hide()
            return
        }

        panel.move(to: origin, animated: shouldAnimate)
        panel.orderFrontRegardless()
    }

    func updateFacingDirection(for window: WindowSnapshot) {
        let identity = WindowIdentity(window: window)

        guard identity == lastWindowIdentity, let lastWindowMidX else {
            facingDirection = .left
            panel.updateFacingDirection(facingDirection)
            lastWindowIdentity = identity
            self.lastWindowMidX = window.frame.midX
            return
        }

        let horizontalMovement = window.frame.midX - lastWindowMidX

        if abs(horizontalMovement) >= 2 {
            facingDirection = horizontalMovement < 0 ? .left : .right
            panel.updateFacingDirection(facingDirection)
        }

        self.lastWindowMidX = window.frame.midX
    }

    func resetMovementTracking() {
        lastWindowIdentity = nil
        lastWindowMidX = nil
        facingDirection = .left
    }

    func overlayOrigin(for targetFrame: CGRect) -> NSPoint? {
        guard let primaryScreen = NSScreen.screens.first else { return nil }

        let overlayTopLeft = CGPoint(
            x: targetFrame.maxX - panelSize.width - edgeInset,
            y: targetFrame.maxY - panelSize.height - edgeInset
        )

        return NSPoint(
            x: overlayTopLeft.x,
            y: primaryScreen.frame.maxY - overlayTopLeft.y - panelSize.height
        )
    }
}

private struct WindowIdentity: Equatable {
    let processIdentifier: pid_t
    let windowID: CGWindowID?
    let title: String?

    init(window: WindowSnapshot) {
        processIdentifier = window.application.processIdentifier
        windowID = window.windowID
        title = window.windowID == nil ? window.title : nil
    }
}
