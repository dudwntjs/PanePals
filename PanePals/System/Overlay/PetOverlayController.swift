import AppKit

@MainActor
final class PetOverlayController: PetOverlayControlling {
    private let panelSize = NSSize(width: 132, height: 112)
    private let edgeInset: CGFloat = 12
    private lazy var panel = PetPanel(contentSize: panelSize)
    private var lastWindowIdentity: WindowIdentity?
    private var lastWindowMidX: CGFloat?
    private var facingDirection: PetFacingDirection = .left

    func show(
        attachedTo window: WindowSnapshot,
        state: PetState,
        movement: PetMovementStyle
    ) {
        present(window: window, state: state, movement: movement)
    }

    func hide() {
        panel.stopMoving()
        panel.orderOut(nil)
    }
}

// MARK: - Positioning

private extension PetOverlayController {
    func present(
        window: WindowSnapshot,
        state: PetState,
        movement: PetMovementStyle
    ) {
        updateFacingDirection(for: window)

        guard let origin = overlayOrigin(for: window.frame, state: state) else {
            hide()
            return
        }

        let presentationDirection: PetFacingDirection = switch state {
        case .running, .hiding: .left
        case .idle, .cleaning, .startled: facingDirection
        }

        panel.updatePresentation(
            state: state,
            direction: presentationDirection,
            isMoving: panel.isVisible && movement != .immediate
        )
        panel.move(
            to: origin,
            smoothingFactor: panel.isVisible ? movement.smoothingFactor : 1
        )
        panel.orderFrontRegardless()
    }

    func updateFacingDirection(for window: WindowSnapshot) {
        let identity = WindowIdentity(window: window)

        guard identity == lastWindowIdentity, let lastWindowMidX else {
            facingDirection = .left
            lastWindowIdentity = identity
            self.lastWindowMidX = window.frame.midX
            return
        }

        let horizontalMovement = window.frame.midX - lastWindowMidX

        if abs(horizontalMovement) >= 2 {
            facingDirection = horizontalMovement < 0 ? .left : .right
        }

        self.lastWindowMidX = window.frame.midX
    }

    func resetMovementTracking() {
        lastWindowIdentity = nil
        lastWindowMidX = nil
        facingDirection = .left
    }

    func overlayOrigin(for targetFrame: CGRect, state: PetState) -> NSPoint? {
        guard let primaryScreen = NSScreen.screens.first else { return nil }

        let xPosition: CGFloat

        switch state {
        case .cleaning,
             .startled:
            xPosition = targetFrame.midX - panelSize.width / 2

        case .running:
            xPosition = targetFrame.maxX - panelSize.width / 2

        case .hiding:
            xPosition = targetFrame.maxX - panelSize.width

        case .idle:
            xPosition = targetFrame.maxX - panelSize.width - edgeInset
        }

        let overlayTopLeft = CGPoint(
            x: xPosition,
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
