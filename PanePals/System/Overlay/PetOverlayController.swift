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
    private var crawlingFrame: CGRect?
    private var crawlDestination: HorizontalEdge = .right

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
        crawlingFrame = nil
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

        if state == .crawling {
            crawlingFrame = window.frame

            if shouldBeginCrawling {
                if lastPresentedState == .startled,
                   identity == lastWindowIdentity {
                    continueCrawling()
                } else {
                    beginCrawling(along: window.frame)
                }
            }

            lastPresentedState = state
            return
        }

        guard let origin = overlayOrigin(for: window.frame, state: state) else {
            hide()
            return
        }

        let presentationDirection: PetFacingDirection = switch state {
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
        guard let startOrigin = crawlingOrigin(
            for: targetFrame,
            edge: .left
        ) else {
            hide()
            return
        }

        crawlingFrame = targetFrame
        crawlDestination = .right
        panel.updatePresentation(
            state: .crawling,
            direction: .left,
            isMoving: true
        )
        panel.move(to: startOrigin, smoothingFactor: 1)
        panel.orderFrontRegardless()

        DispatchQueue.main.async { [weak self] in
            self?.continueCrawling()
        }
    }

    func continueCrawling() {
        guard lastPresentedState == .crawling || lastPresentedState == .startled,
              let crawlingFrame,
              let destination = crawlingOrigin(
                  for: crawlingFrame,
                  edge: crawlDestination
              ) else { return }

        let destinationEdge = crawlDestination
        let direction: PetFacingDirection = destinationEdge == .right
            ? .left
            : .right

        panel.updatePresentation(
            state: .crawling,
            direction: direction,
            isMoving: true
        )
        panel.move(
            to: destination,
            smoothingFactor: PetMovementStyle.crawling.smoothingFactor
        ) { [weak self] in
            guard let self, lastPresentedState == .crawling else { return }

            crawlDestination = destinationEdge.opposite
            continueCrawling()
        }
    }

    func crawlingOrigin(
        for targetFrame: CGRect,
        edge: HorizontalEdge
    ) -> NSPoint? {
        guard let primaryScreen = NSScreen.screens.first else { return nil }

        let xPosition = edge == .left
            ? targetFrame.minX + horizontalEdgeInset
            : targetFrame.maxX - panelSize.width - horizontalEdgeInset
        let overlayTopLeftY = targetFrame.maxY
            - panelSize.height
            + baselineOverlap

        return NSPoint(
            x: xPosition,
            y: primaryScreen.frame.maxY - overlayTopLeftY - panelSize.height
        )
    }
}

private enum HorizontalEdge {
    case left
    case right

    var opposite: HorizontalEdge {
        self == .left ? .right : .left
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
