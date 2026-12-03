import CoreGraphics
import Observation

@MainActor
@Observable
final class AppState {
    var isPetEnabled = true {
        didSet {
            petBehaviorController.update(
                for: activeWindowState,
                isEnabled: isPetEnabled
            )
        }
    }
    var petSpeed: PetSpeed = .normal {
        didSet {
            petBehaviorController.updateSpeed(petSpeed)
        }
    }
    var permissionState: PermissionState = .unknown
    var activeWindowState: ActiveWindowState = .idle

    private let accessibilityPermissionService: AccessibilityPermissionChecking
    private let activeWindowTracker: ActiveWindowTracking
    private let petBehaviorController: PetBehaviorController
    private var isWindowTrackingStarted = false

    init(
        accessibilityPermissionService: AccessibilityPermissionChecking = AccessibilityPermissionService(),
        activeWindowTracker: ActiveWindowTracking? = nil,
        petOverlayController: PetOverlayControlling? = nil
    ) {
        self.accessibilityPermissionService = accessibilityPermissionService
        self.activeWindowTracker = activeWindowTracker ?? ActiveWindowTracker()
        self.petBehaviorController = PetBehaviorController(
            overlayController: petOverlayController ?? PetOverlayController()
        )
    }

    func refreshAccessibilityPermission() {
        permissionState = accessibilityPermissionService.authorizationStatus(prompt: false)
        updateWindowTracking()
    }

    func requestAccessibilityPermission() {
        permissionState = accessibilityPermissionService.authorizationStatus(prompt: true)
        updateWindowTracking()
    }

    private func updateWindowTracking() {
        guard permissionState == .authorized else {
            activeWindowTracker.stop()
            petBehaviorController.reset()
            activeWindowState = .permissionRequired
            isWindowTrackingStarted = false
            return
        }

        guard !isWindowTrackingStarted else { return }

        isWindowTrackingStarted = true
        activeWindowTracker.start { [weak self] state in
            guard let self else { return }

            activeWindowState = state
            petBehaviorController.update(for: state, isEnabled: isPetEnabled)
        }
    }
}

enum PetSpeed: String, CaseIterable, Identifiable {
    case slow
    case normal
    case fast

    var id: Self { self }

    var title: String {
        switch self {
        case .slow: "느리게"
        case .normal: "보통"
        case .fast: "빠르게"
        }
    }

    var multiplier: CGFloat {
        switch self {
        case .slow: 0.65
        case .normal: 1
        case .fast: 1.55
        }
    }
}

enum PermissionState {
    case unknown
    case denied
    case authorized
}
