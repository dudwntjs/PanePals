import AppKit

@MainActor
final class PetOverlayController: PetOverlayControlling {
    private let panelSize = NSSize(width: 132, height: 112)
    private let horizontalEdgeInset: CGFloat = 12
    private let baselineOverlap: CGFloat = 22
    private lazy var panel = PetPanel(contentSize: panelSize)
    private var lastWindowIdentity: WindowIdentity?
    private var lastWindowMidX: CGFloat?
    private var lastPresentedState: PetState?
    private var facingDirection: PetFacingDirection = .left
    private var escapeEdge: HorizontalEdge = .right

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
        lastPresentedState = nil
    }
}

// MARK: - Positioning

private extension PetOverlayController {
    func present(
        window: WindowSnapshot,
        state: PetState,
        movement: PetMovementStyle
    ) {
        let identity = WindowIdentity(window: window)
        let shouldBeginCrawling = state == .crawling
            && (lastPresentedState != .crawling || identity != lastWindowIdentity)

        updateFacingDirection(for: window)

        if state == .startled {
            escapeEdge = closestEdge(of: window.frame)
        }

        if shouldBeginCrawling {
            beginCrawling(along: window.frame)
            lastPresentedState = state
            return
        }

        guard let origin = overlayOrigin(for: window.frame, state: state) else {
            hide()
            return
        }

        let presentationDirection: PetFacingDirection = switch state {
        case .running, .hiding:
            escapeEdge == .right ? .left : .right

        case .idle, .crawling, .startled: facingDirection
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
        lastPresentedState = state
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
        case .crawling:
            xPosition = targetFrame.minX + horizontalEdgeInset

        case .startled:
            return panel.frame.origin

        case .running:
            xPosition = escapeEdge == .left
                ? targetFrame.minX - panelSize.width / 2
                : targetFrame.maxX - panelSize.width / 2

        case .hiding:
            xPosition = escapeEdge == .left
                ? targetFrame.minX
                : targetFrame.maxX - panelSize.width

        case .idle:
            xPosition = targetFrame.maxX - panelSize.width - horizontalEdgeInset
        }

        let overlayTopLeft = CGPoint(
            x: xPosition,
            y: targetFrame.maxY - panelSize.height + baselineOverlap
        )

        return NSPoint(
            x: overlayTopLeft.x,
            y: primaryScreen.frame.maxY - overlayTopLeft.y - panelSize.height
        )
    }

    func beginCrawling(along targetFrame: CGRect) {
        guard let startOrigin = overlayOrigin(for: targetFrame, state: .idle),
              let endOrigin = overlayOrigin(for: targetFrame, state: .crawling) else {
            hide()
            return
        }

        panel.updatePresentation(
            state: .crawling,
            direction: .right,
            isMoving: true
        )
        panel.move(to: startOrigin, smoothingFactor: 1)
        panel.orderFrontRegardless()

        let panel = panel

        DispatchQueue.main.async { [weak panel] in
            panel?.move(
                to: endOrigin,
                smoothingFactor: PetMovementStyle.crawling.smoothingFactor
            )
        }
    }

    func closestEdge(of targetFrame: CGRect) -> HorizontalEdge {
        panel.frame.midX <= targetFrame.midX ? .left : .right
    }
}

private enum HorizontalEdge {
    case left
    case right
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
