import CoreGraphics
import XCTest
@testable import PanePals

@MainActor
final class PetBehaviorControllerTests: XCTestCase {
    func testFirstActiveWindowStartsCrawlingImmediately() {
        let overlay = PetOverlaySpy()
        let controller = PetBehaviorController(
            overlayController: overlay,
            currentTime: { 0 }
        )
        let window = makeWindow(id: 1, x: 0)

        controller.update(for: .active(window), isEnabled: true)

        XCTAssertEqual(overlay.lastWindow?.windowID, window.windowID)
        XCTAssertEqual(overlay.lastState, .crawling)
        XCTAssertEqual(overlay.lastMovement, .crawling)
        controller.reset()
    }

    func testChangingActiveWindowStartlesThenCrawlsOnNewWindow() {
        var time: TimeInterval = 0
        let overlay = PetOverlaySpy()
        let controller = PetBehaviorController(
            overlayController: overlay,
            currentTime: { time }
        )
        let firstWindow = makeWindow(id: 1, x: 0)
        let secondWindow = makeWindow(id: 2, x: 500)

        controller.update(for: .active(firstWindow), isEnabled: true)
        controller.update(for: .active(secondWindow), isEnabled: true)

        XCTAssertEqual(overlay.lastWindow?.windowID, secondWindow.windowID)
        XCTAssertEqual(overlay.lastState, .startled)

        time = 0.71
        controller.processTime()

        XCTAssertEqual(overlay.lastWindow?.windowID, secondWindow.windowID)
        XCTAssertEqual(overlay.lastState, .crawling)
        XCTAssertEqual(overlay.lastMovement, .crawling)
        controller.reset()
    }

    func testRepeatedUpdatesForSameWindowKeepCrawling() {
        let overlay = PetOverlaySpy()
        let controller = PetBehaviorController(
            overlayController: overlay,
            currentTime: { 0 }
        )
        let window = makeWindow(id: 1, x: 0)

        controller.update(for: .active(window), isEnabled: true)
        controller.update(for: .active(window), isEnabled: true)

        XCTAssertEqual(overlay.lastState, .crawling)
        XCTAssertFalse(overlay.states.contains(.startled))
        controller.reset()
    }

    func testUpdatingSpeedForwardsMultiplierToOverlay() {
        let overlay = PetOverlaySpy()
        let controller = PetBehaviorController(
            overlayController: overlay,
            currentTime: { 0 }
        )

        controller.updateSpeed(.fast)

        XCTAssertEqual(overlay.lastSpeedMultiplier, PetSpeed.fast.multiplier)
    }

    private func makeWindow(id: CGWindowID, x: CGFloat) -> WindowSnapshot {
        WindowSnapshot(
            application: ApplicationSnapshot(
                name: "테스트 앱",
                bundleIdentifier: "com.panepals.test",
                processIdentifier: 100
            ),
            windowID: id,
            title: "테스트 창",
            frame: CGRect(x: x, y: 100, width: 400, height: 300),
            isMinimized: false
        )
    }
}

@MainActor
private final class PetOverlaySpy: PetOverlayControlling {
    private(set) var lastWindow: WindowSnapshot?
    private(set) var lastState: PetState?
    private(set) var lastMovement: PetMovementStyle?
    private(set) var states: [PetState] = []
    private(set) var lastSpeedMultiplier: CGFloat?

    func show(
        attachedTo window: WindowSnapshot,
        state: PetState,
        movement: PetMovementStyle
    ) {
        lastWindow = window
        lastState = state
        lastMovement = movement
        states.append(state)
    }

    func hide() {}

    func setSpeedMultiplier(_ multiplier: CGFloat) {
        lastSpeedMultiplier = multiplier
    }
}
