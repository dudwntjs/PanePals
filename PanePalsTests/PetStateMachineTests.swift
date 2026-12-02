import XCTest
@testable import PanePals

final class PetStateMachineTests: XCTestCase {
    private let durations = PetStateDurations(
        startled: 1,
        running: 2,
        hiding: 3
    )

    func testCleaningStartsAndStopsOnlyFromAllowedStates() {
        var machine = PetStateMachine(durations: durations)

        XCTAssertEqual(machine.handle(.startCleaning, at: 0), .cleaning)
        XCTAssertEqual(machine.handle(.startCleaning, at: 0.5), .cleaning)
        XCTAssertEqual(machine.handle(.stopCleaning, at: 1), .idle)
        XCTAssertEqual(machine.handle(.stopCleaning, at: 1.5), .idle)
    }

    func testStartledSequenceAdvancesUsingProvidedTime() {
        var machine = PetStateMachine(durations: durations)

        XCTAssertEqual(machine.handle(.startled, at: 10), .startled)
        XCTAssertEqual(machine.advance(to: 10.9), .startled)
        XCTAssertEqual(machine.advance(to: 11), .running)
        XCTAssertEqual(machine.advance(to: 13), .hiding)
        XCTAssertEqual(machine.advance(to: 16), .idle)
    }

    func testLargeTimeJumpProcessesEveryScheduledTransition() {
        var machine = PetStateMachine(durations: durations)

        machine.handle(.startled, at: 0)

        XCTAssertEqual(machine.advance(to: 100), .idle)
    }

    func testRepeatedStartledEventDoesNotRestartSequence() {
        var machine = PetStateMachine(durations: durations)

        machine.handle(.startled, at: 0)
        machine.handle(.startled, at: 0.8)

        XCTAssertEqual(machine.advance(to: 1), .running)
    }

    func testResetCancelsScheduledTransition() {
        var machine = PetStateMachine(durations: durations)

        machine.handle(.startled, at: 0)
        XCTAssertEqual(machine.handle(.reset, at: 0.5), .idle)
        XCTAssertEqual(machine.advance(to: 100), .idle)
    }
}
