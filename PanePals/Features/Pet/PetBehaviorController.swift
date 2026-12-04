import CoreGraphics
import Foundation

@MainActor
final class PetBehaviorController {
    private let currentTime: () -> TimeInterval
    private let overlayController: PetOverlayControlling

    private var stateMachine: PetStateMachine
    private var activeWindow: WindowSnapshot?
    private var targetWindow: WindowSnapshot?
    private var updateTimer: Timer?

    init(
        overlayController: PetOverlayControlling,
        currentTime: @escaping () -> TimeInterval = {
            ProcessInfo.processInfo.systemUptime
        }
    ) {
        self.overlayController = overlayController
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
        targetWindow = nil
        stopTimer()
        overlayController.hide()
    }

    func updateSpeed(_ speed: PetSpeed) {
        overlayController.setSpeedMultiplier(speed.multiplier)
    }

    func processTime() {
        let previousState = stateMachine.state
        stateMachine.advance(to: currentTime())

        guard stateMachine.state != previousState else { return }

        renderCurrentState()

        if stateMachine.state == .crawling {
            stopTimer()
        }
    }
}

private extension PetBehaviorController {
    func handleActiveWindow(_ window: WindowSnapshot) {
        let previousWindow = activeWindow
        let didChangeWindow = previousWindow?.identity != window.identity

        activeWindow = window
        targetWindow = window

        if stateMachine.state == .idle {
            stateMachine.handle(.startCrawling, at: currentTime())
        } else if didChangeWindow {
            stateMachine.handle(.startled, at: currentTime())
        }

        renderCurrentState()

        if stateMachine.state == .startled {
            startTimerIfNeeded()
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
