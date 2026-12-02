import Foundation

struct PetStateDurations: Equatable {
    let startled: TimeInterval
    let running: TimeInterval
    let hiding: TimeInterval

    static let standard = PetStateDurations(
        startled: 0.25,
        running: 0.6,
        hiding: 1.5
    )
}

struct PetStateMachine {
    private(set) var state: PetState

    private let durations: PetStateDurations
    private var scheduledTransition: ScheduledTransition?

    init(
        initialState: PetState = .idle,
        durations: PetStateDurations = .standard,
        currentTime: TimeInterval = 0
    ) {
        state = initialState
        self.durations = durations
        scheduledTransition = Self.schedule(
            for: initialState,
            enteredAt: currentTime,
            durations: durations
        )
    }

    @discardableResult
    mutating func handle(_ event: PetEvent, at time: TimeInterval) -> PetState {
        advance(to: time)

        guard let nextState = nextState(for: event) else { return state }

        transition(to: nextState, at: time)
        return state
    }

    @discardableResult
    mutating func advance(to time: TimeInterval) -> PetState {
        while let scheduledTransition, scheduledTransition.time <= time {
            transition(
                to: scheduledTransition.state,
                at: scheduledTransition.time
            )
        }

        return state
    }
}

private extension PetStateMachine {
    struct ScheduledTransition {
        let state: PetState
        let time: TimeInterval
    }

    func nextState(for event: PetEvent) -> PetState? {
        switch (state, event) {
        case (.idle, .startCleaning):
            return .cleaning

        case (.cleaning, .stopCleaning):
            return .idle

        case (.idle, .startled),
             (.cleaning, .startled):
            return .startled

        case (_, .reset):
            return .idle

        default:
            return nil
        }
    }

    mutating func transition(to newState: PetState, at time: TimeInterval) {
        guard state != newState else { return }

        state = newState
        scheduledTransition = Self.schedule(
            for: newState,
            enteredAt: time,
            durations: durations
        )
    }

    static func schedule(
        for state: PetState,
        enteredAt time: TimeInterval,
        durations: PetStateDurations
    ) -> ScheduledTransition? {
        switch state {
        case .startled:
            return ScheduledTransition(
                state: .running,
                time: time + durations.startled
            )

        case .running:
            return ScheduledTransition(
                state: .hiding,
                time: time + durations.running
            )

        case .hiding:
            return ScheduledTransition(
                state: .idle,
                time: time + durations.hiding
            )

        case .idle,
             .cleaning:
            return nil
        }
    }
}
