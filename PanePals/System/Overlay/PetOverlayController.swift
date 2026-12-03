import AppKit

@MainActor
final class PetOverlayController: PetOverlayControlling {
    private let panelSize = NSSize(width: 112, height: 112)
    private let edgeOverlap: CGFloat = 28
    private let baseCrawlingSpeed: CGFloat = 82
    private var speedMultiplier: CGFloat = 1
    private lazy var panel = PetPanel(contentSize: panelSize)
    private var lastWindowIdentity: WindowIdentity?
    private var lastPresentedState: PetState?
    private var crawlingFrame: CGRect?
    private var crawlDestination: CrawlWaypoint = .bottomRight
    private var crawlRotationDegrees: Double = 0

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

    func setSpeedMultiplier(_ multiplier: CGFloat) {
        speedMultiplier = multiplier

        if lastPresentedState == .crawling {
            continueCrawling()
        }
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
        let isSameWindow = identity == lastWindowIdentity
        let shouldBeginCrawling = state == .crawling
            && (lastPresentedState != .crawling || !isSameWindow)

        lastWindowIdentity = identity

        if state == .crawling {
            crawlingFrame = window.frame

            if shouldBeginCrawling {
                if lastPresentedState == .startled,
                   isSameWindow {
                    continueCrawling()
                } else {
                    beginCrawling(along: window.frame)
                }
            } else {
                continueCrawling()
            }

            lastPresentedState = state
            return
        }

        if state == .startled, !isSameWindow {
            crawlingFrame = window.frame
            crawlDestination = .bottomRight
            crawlRotationDegrees = 0
        }

        let origin = state == .startled && !isSameWindow
            ? crawlingOrigin(for: window.frame, waypoint: .bottomLeft)
            : overlayOrigin(for: window.frame, state: state)

        guard let origin else {
            hide()
            return
        }

        panel.updatePresentation(
            state: state,
            direction: .left,
            isMoving: panel.isVisible && movement != .immediate,
            rotationDegrees: state == .startled ? crawlRotationDegrees : 0
        )
        panel.move(
            to: origin,
            smoothingFactor: panel.isVisible ? movement.smoothingFactor : 1
        )
        panel.orderFrontRegardless()
        lastPresentedState = state
    }

    func overlayOrigin(for targetFrame: CGRect, state: PetState) -> NSPoint? {
        switch state {
        case .crawling:
            return crawlingOrigin(for: targetFrame, waypoint: .bottomLeft)

        case .startled:
            return panel.frame.origin

        case .idle:
            return crawlingOrigin(for: targetFrame, waypoint: .bottomLeft)
        }
    }

    func beginCrawling(along targetFrame: CGRect) {
        guard let startOrigin = crawlingOrigin(
            for: targetFrame,
            waypoint: .bottomLeft
        ) else {
            hide()
            return
        }

        crawlingFrame = targetFrame
        crawlDestination = .bottomRight
        crawlRotationDegrees = 0
        panel.updatePresentation(
            state: .crawling,
            direction: .left,
            isMoving: true,
            rotationDegrees: crawlRotationDegrees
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
                  waypoint: crawlDestination
              ) else { return }

        let destinationWaypoint = crawlDestination
        crawlRotationDegrees = destinationWaypoint.rotationDegrees

        panel.updatePresentation(
            state: .crawling,
            direction: .left,
            isMoving: true,
            rotationDegrees: crawlRotationDegrees
        )
        panel.move(
            to: destination,
            pointsPerSecond: baseCrawlingSpeed * speedMultiplier
        ) { [weak self] in
            guard let self, lastPresentedState == .crawling else { return }

            crawlDestination = destinationWaypoint.next
            continueCrawling()
        }
    }

    func crawlingOrigin(
        for targetFrame: CGRect,
        waypoint: CrawlWaypoint
    ) -> NSPoint? {
        guard let primaryScreen = NSScreen.screens.first else { return nil }

        let leftX = targetFrame.minX - edgeOverlap
        let rightX = targetFrame.maxX - panelSize.width + edgeOverlap
        let bottomY = primaryScreen.frame.maxY - targetFrame.maxY - edgeOverlap
        let topY = primaryScreen.frame.maxY
            - targetFrame.minY
            - panelSize.height
            + edgeOverlap

        switch waypoint {
        case .bottomLeft:
            return NSPoint(x: leftX, y: bottomY)

        case .bottomRight:
            return NSPoint(x: rightX, y: bottomY)

        case .topRight:
            return NSPoint(x: rightX, y: topY)

        case .topLeft:
            return NSPoint(x: leftX, y: topY)
        }
    }
}

private enum CrawlWaypoint {
    case bottomLeft
    case bottomRight
    case topRight
    case topLeft

    var next: CrawlWaypoint {
        switch self {
        case .bottomLeft: .bottomRight
        case .bottomRight: .topRight
        case .topRight: .topLeft
        case .topLeft: .bottomLeft
        }
    }

    var rotationDegrees: Double {
        switch self {
        case .bottomRight: 0
        case .topRight: -90
        case .topLeft: 180
        case .bottomLeft: 90
        }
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
