import Observation

@MainActor
@Observable
final class AppState {
    var isPetEnabled = true
    var permissionState: PermissionState = .unknown
}

enum PermissionState {
    case unknown
    case denied
    case authorized
}
