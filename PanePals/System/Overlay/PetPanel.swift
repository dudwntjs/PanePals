import AppKit
import SwiftUI

@MainActor
final class PetPanel: NSPanel {
    private let snapDistance: CGFloat = 0.5
    private let hostingView: NSHostingView<PetOverlayView>
    private var movementTimer: Timer?
    private var movementCompletion: (() -> Void)?
    private var smoothingFactor: CGFloat = 0.35
    private var movementSpeed: CGFloat?
    private var targetOrigin: NSPoint?

    init(contentSize: NSSize) {
        hostingView = NSHostingView(
            rootView: PetOverlayView(
                state: .idle,
                direction: .left,
                isMoving: false,
                rotationDegrees: 0
            )
        )

        super.init(
            contentRect: NSRect(origin: .zero, size: contentSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        configurePanel(contentSize: contentSize)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func updatePresentation(
        state: PetState,
        direction: PetFacingDirection,
        isMoving: Bool,
        rotationDegrees: Double
    ) {
        hostingView.rootView = PetOverlayView(
            state: state,
            direction: direction,
            isMoving: isMoving,
            rotationDegrees: rotationDegrees
        )
    }

    func move(
        to origin: NSPoint,
        smoothingFactor: CGFloat,
        completion: (() -> Void)? = nil
    ) {
        guard smoothingFactor < 1 else {
            stopMoving()
            setFrameOrigin(origin)
            completion?()
            return
        }

        self.smoothingFactor = smoothingFactor
        movementSpeed = nil
        targetOrigin = origin
        movementCompletion = completion
        startMovementTimerIfNeeded()
    }

    func move(
        to origin: NSPoint,
        pointsPerSecond: CGFloat,
        completion: (() -> Void)? = nil
    ) {
        movementSpeed = pointsPerSecond
        targetOrigin = origin
        movementCompletion = completion
        startMovementTimerIfNeeded()
    }

    func stopMoving() {
        movementTimer?.invalidate()
        movementTimer = nil
        movementSpeed = nil
        targetOrigin = nil
        movementCompletion = nil
    }

    private func configurePanel(contentSize: NSSize) {
        hostingView.frame = NSRect(origin: .zero, size: contentSize)

        contentView = hostingView
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = true
        acceptsMouseMovedEvents = false
        isFloatingPanel = true
        becomesKeyOnlyIfNeeded = true
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        level = .floating
        collectionBehavior = [
            .canJoinAllSpaces,
            .canJoinAllApplications,
            .ignoresCycle,
            .transient
        ]
    }

    private func startMovementTimerIfNeeded() {
        guard movementTimer == nil else { return }

        let timer = Timer(timeInterval: 1 / 60, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateInterpolatedOrigin()
            }
        }

        movementTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func updateInterpolatedOrigin() {
        guard let targetOrigin else {
            stopMoving()
            return
        }

        let currentOrigin = frame.origin
        let deltaX = targetOrigin.x - currentOrigin.x
        let deltaY = targetOrigin.y - currentOrigin.y

        guard hypot(deltaX, deltaY) > snapDistance else {
            let completion = movementCompletion
            setFrameOrigin(targetOrigin)
            stopMoving()
            completion?()
            return
        }

        if let movementSpeed {
            let distance = hypot(deltaX, deltaY)
            let step = min(movementSpeed / 60, distance)
            setFrameOrigin(
                NSPoint(
                    x: currentOrigin.x + deltaX / distance * step,
                    y: currentOrigin.y + deltaY / distance * step
                )
            )
        } else {
            setFrameOrigin(
                NSPoint(
                    x: currentOrigin.x + deltaX * smoothingFactor,
                    y: currentOrigin.y + deltaY * smoothingFactor
                )
            )
        }
    }
}
