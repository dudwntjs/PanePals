import CoreGraphics
import Foundation

@MainActor
final class PetBehaviorController {
    private let inactivityDelay: TimeInterval
    private let currentTime: () -> TimeInterval
    private let overlayController: PetOverlayControlling

    private var stateMachine: PetStateMachine
    private var activeWindow: WindowSnapshot?
    private var candidateWindow: WindowSnapshot?
    private var candidateSince: TimeInterval?
    private var targetWindow: WindowSnapshot?
    private var updateTimer: Timer?

    init(
        overlayController: PetOverlayControlling,
        inactivityDelay: TimeInterval = 3,
        currentTime: @escaping () -> TimeInterval = {
            ProcessInfo.processInfo.systemUptime
        }
    ) {
        self.overlayController = overlayController
        self.inactivityDelay = inactivityDelay
        self.currentTime = currentTime
        stateMachine = PetStateMachine(currentTime: currentTime())
    }

    func update(for state: ActiveWindowState, isEnabled: Bool) {
        guard isEnabled else {
            reset()
            return
        }

        switch state {
        case let .active(window):
            handleActiveWindow(window)

        case .minimized:
            overlayController.hide()

        case .idle,
             .permissionRequired,
             .noActiveApplication,
             .noFocusedWindow,
             .closed:
            reset()
        }
    }

    func reset() {
        stateMachine.handle(.reset, at: currentTime())
        activeWindow = nil
        candidateWindow = nil
        candidateSince = nil
        targetWindow = nil
        stopTimer()
        overlayController.hide()
    }

    func processTime() {
        let now = currentTime()

        startCrawlingIfNeeded(at: now)

        let previousState = stateMachine.state
        stateMachine.advance(to: now)

        if stateMachine.state != previousState {
            renderCurrentState()
        }

        if stateMachine.state == .idle, candidateWindow == nil {
            targetWindow = nil
            stopTimer()

            if let activeWindow {
                overlayController.show(
                    attachedTo: activeWindow,
                    state: .idle,
                    movement: .gentle
                )
            } else {
                overlayController.hide()
            }
        }
    }
}

private extension PetBehaviorController {
    func handleActiveWindow(_ window: WindowSnapshot) {
        let now = currentTime()

        if let targetWindow,
           targetWindow.identity == window.identity,
           stateMachine.state == .crawling {
            activeWindow = window
            candidateWindow = nil
            candidateSince = nil
            stateMachine.handle(.startled, at: now)
            renderCurrentState()
            startTimerIfNeeded()
            return
        }

        let previousWindow = activeWindow
        activeWindow = window

        if stateMachine.state == .idle,
           let previousWindow,
           previousWindow.identity != window.identity {
            candidateWindow = previousWindow
            candidateSince = now
            startTimerIfNeeded()
        }

        if stateMachine.state == .idle {
            overlayController.show(
                attachedTo: window,
                state: .idle,
                movement: .fast
            )
        }
    }

    func startTimerIfNeeded() {
        guard updateTimer == nil else { return }

        let timer = Timer(timeInterval: 1 / 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.processTime()
            }
        }

        updateTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func stopTimer() {
        updateTimer?.invalidate()
        updateTimer = nil
    }

    func startCrawlingIfNeeded(at time: TimeInterval) {
        guard stateMachine.state == .idle,
              let candidateWindow,
              let candidateSince,
              time - candidateSince >= inactivityDelay,
              candidateWindow.identity != activeWindow?.identity else { return }

        targetWindow = candidateWindow
        self.candidateWindow = nil
        self.candidateSince = nil
        stateMachine.handle(.startCrawling, at: time)
        renderCurrentState()
    }

    func renderCurrentState() {
        guard let targetWindow else { return }

        overlayController.show(
            attachedTo: targetWindow,
            state: stateMachine.state,
            movement: movementStyle(for: stateMachine.state)
        )
    }

    func movementStyle(for state: PetState) -> PetMovementStyle {
        switch state {
        case .crawling:
            return .crawling

        case .startled:
            return .immediate

        case .running,
             .hiding:
            return .fast

        case .idle:
            return .gentle
        }
    }
}

private extension WindowSnapshot {
    var identity: PetWindowIdentity {
        PetWindowIdentity(window: self)
    }
}

private struct PetWindowIdentity: Equatable {
    let processIdentifier: pid_t
    let windowID: CGWindowID?
    let title: String?

    init(window: WindowSnapshot) {
        processIdentifier = window.application.processIdentifier
        windowID = window.windowID
        title = window.windowID == nil ? window.title : nil
    }
}
