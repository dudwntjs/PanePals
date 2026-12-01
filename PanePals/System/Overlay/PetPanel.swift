import AppKit
import QuartzCore
import SwiftUI

@MainActor
final class PetPanel: NSPanel {
    private let hostingView: NSHostingView<PetOverlayView>

    init(contentSize: NSSize) {
        hostingView = NSHostingView(rootView: PetOverlayView(direction: .left))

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

    func updateFacingDirection(_ direction: PetFacingDirection) {
        hostingView.rootView = PetOverlayView(direction: direction)
    }

    func move(to origin: NSPoint, animated: Bool) {
        guard animated else {
            setFrameOrigin(origin)
            return
        }

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.08
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            animator().setFrameOrigin(origin)
        }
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
}
