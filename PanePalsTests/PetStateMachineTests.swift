import XCTest
@testable import PanePals

final class PetStateMachineTests: XCTestCase {
    private let durations = PetStateDurations(
        startled: 1
    )

    func testCrawlingStartsAndStopsOnlyFromAllowedStates() {
        var machine = PetStateMachine(durations: durations)

        XCTAssertEqual(machine.handle(.startCrawling, at: 0), .crawling)
        XCTAssertEqual(machine.handle(.startCrawling, at: 0.5), .crawling)
        XCTAssertEqual(machine.handle(.stopCrawling, at: 1), .idle)
        XCTAssertEqual(machine.handle(.stopCrawling, at: 1.5), .idle)
    }

    func testStartledReturnsToCrawlingUsingProvidedTime() {
        var machine = PetStateMachine(durations: durations)

        XCTAssertEqual(machine.handle(.startled, at: 10), .startled)
        XCTAssertEqual(machine.advance(to: 10.9), .startled)
        XCTAssertEqual(machine.advance(to: 11), .crawling)
        XCTAssertEqual(machine.advance(to: 16), .crawling)
    }

    func testLargeTimeJumpProcessesEveryScheduledTransition() {
        var machine = PetStateMachine(durations: durations)

        machine.handle(.startled, at: 0)

        XCTAssertEqual(machine.advance(to: 100), .crawling)
    }

    func testRepeatedStartledEventDoesNotRestartSequence() {
        var machine = PetStateMachine(durations: durations)

        machine.handle(.startled, at: 0)
        machine.handle(.startled, at: 0.8)

        XCTAssertEqual(machine.advance(to: 1), .crawling)
    }

    func testResetCancelsScheduledTransition() {
        var machine = PetStateMachine(durations: durations)

        machine.handle(.startled, at: 0)
        XCTAssertEqual(machine.handle(.reset, at: 0.5), .idle)
        XCTAssertEqual(machine.advance(to: 100), .idle)
    }
}
