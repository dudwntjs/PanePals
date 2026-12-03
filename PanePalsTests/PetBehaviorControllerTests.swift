import CoreGraphics
import XCTest
@testable import PanePals

@MainActor
final class PetBehaviorControllerTests: XCTestCase {
    func testInactiveWindowStartsCrawlingAndStartlesWhenSelectedAgain() {
        var time: TimeInterval = 0
        let overlay = PetOverlaySpy()
        let controller = PetBehaviorController(
            overlayController: overlay,
            inactivityDelay: 3,
            currentTime: { time }
        )
        let firstWindow = makeWindow(id: 1, x: 0)
        let secondWindow = makeWindow(id: 2, x: 500)

        controller.update(for: .active(firstWindow), isEnabled: true)
        controller.update(for: .active(secondWindow), isEnabled: true)

        time = 2.9
        controller.processTime()
        XCTAssertEqual(overlay.lastState, .idle)

        time = 3
        controller.processTime()
        XCTAssertEqual(overlay.lastWindow?.windowID, firstWindow.windowID)
        XCTAssertEqual(overlay.lastState, .crawling)
        XCTAssertEqual(overlay.lastMovement, .crawling)

        controller.update(for: .active(firstWindow), isEnabled: true)
        XCTAssertEqual(overlay.lastState, .startled)

        time = 3.71
        controller.processTime()
        XCTAssertEqual(overlay.lastState, .crawling)
        XCTAssertEqual(overlay.lastMovement, .crawling)

        controller.update(for: .active(firstWindow), isEnabled: true)
        XCTAssertEqual(overlay.lastState, .crawling)

        controller.reset()
    }

    func testRepeatedUpdatesForSameWindowDoNotCreateCrawlingCandidate() {
        var time: TimeInterval = 0
        let overlay = PetOverlaySpy()
        let controller = PetBehaviorController(
            overlayController: overlay,
            inactivityDelay: 3,
            currentTime: { time }
        )
        let window = makeWindow(id: 1, x: 0)

        controller.update(for: .active(window), isEnabled: true)
        controller.update(for: .active(window), isEnabled: true)
        time = 10
        controller.processTime()

        XCTAssertFalse(overlay.states.contains(.crawling))
        controller.reset()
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
}
