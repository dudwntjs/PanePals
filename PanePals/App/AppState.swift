import Observation

@MainActor
@Observable
final class AppState {
    var isPetEnabled = true
    var permissionState: PermissionState = .unknown

    private let accessibilityPermissionService: AccessibilityPermissionChecking

    init(
        accessibilityPermissionService: AccessibilityPermissionChecking = AccessibilityPermissionService()
    ) {
        self.accessibilityPermissionService = accessibilityPermissionService
    }

    func refreshAccessibilityPermission() {
        permissionState = accessibilityPermissionService.authorizationStatus(prompt: false)
    }

    func requestAccessibilityPermission() {
        permissionState = accessibilityPermissionService.authorizationStatus(prompt: true)
    }
}

enum PermissionState {
    case unknown
    case denied
    case authorized
}
