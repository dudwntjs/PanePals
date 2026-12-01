import Observation

@MainActor
@Observable
final class AppState {
    var isPetEnabled = true
    var permissionState: PermissionState = .unknown
    var activeWindowState: ActiveWindowState = .idle

    private let accessibilityPermissionService: AccessibilityPermissionChecking
    private let activeWindowTracker: ActiveWindowTracking
    private var isWindowTrackingStarted = false

    init(
        accessibilityPermissionService: AccessibilityPermissionChecking = AccessibilityPermissionService(),
        activeWindowTracker: ActiveWindowTracking? = nil
    ) {
        self.accessibilityPermissionService = accessibilityPermissionService
        self.activeWindowTracker = activeWindowTracker ?? ActiveWindowTracker()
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
            activeWindowState = .permissionRequired
            isWindowTrackingStarted = false
            return
        }

        guard !isWindowTrackingStarted else { return }

        isWindowTrackingStarted = true
        activeWindowTracker.start { [weak self] state in
            self?.activeWindowState = state
        }
    }
}

enum PermissionState {
    case unknown
    case denied
    case authorized
}
