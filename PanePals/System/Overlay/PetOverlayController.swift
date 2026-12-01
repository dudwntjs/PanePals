import AppKit

@MainActor
final class PetOverlayController: PetOverlayControlling {
    private let panelSize = NSSize(width: 96, height: 80)
    private let edgeInset: CGFloat = 12
    private lazy var panel = PetPanel(contentSize: panelSize)

    func update(for state: ActiveWindowState, isEnabled: Bool) {
        guard isEnabled else {
            hide()
            return
        }

        switch state {
        case let .active(window):
            show(attachedTo: window.frame)

        case .idle,
             .permissionRequired,
             .noActiveApplication,
             .noFocusedWindow,
             .minimized,
             .closed:
            hide()
        }
    }

    func hide() {
        panel.orderOut(nil)
    }
}

// MARK: - Positioning

private extension PetOverlayController {
    func show(attachedTo targetFrame: CGRect) {
        guard let origin = overlayOrigin(for: targetFrame) else {
            hide()
            return
        }

        panel.setFrameOrigin(origin)
        panel.orderFrontRegardless()
    }

    func overlayOrigin(for targetFrame: CGRect) -> NSPoint? {
        guard let primaryScreen = NSScreen.screens.first else { return nil }

        let overlayTopLeft = CGPoint(
            x: targetFrame.maxX - panelSize.width - edgeInset,
            y: targetFrame.maxY - panelSize.height - edgeInset
        )

        return NSPoint(
            x: overlayTopLeft.x,
            y: primaryScreen.frame.maxY - overlayTopLeft.y - panelSize.height
        )
    }
}
