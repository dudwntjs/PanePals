import CoreGraphics

struct ApplicationSnapshot: Equatable {
    let name: String
    let bundleIdentifier: String?
    let processIdentifier: pid_t
}

struct WindowSnapshot: Equatable {
    let application: ApplicationSnapshot
    let windowID: CGWindowID?
    let title: String?
    let frame: CGRect
    let isMinimized: Bool
}

enum ActiveWindowState: Equatable {
    case idle
    case permissionRequired
    case noActiveApplication
    case noFocusedWindow(ApplicationSnapshot)
    case active(WindowSnapshot)
    case minimized(WindowSnapshot)
    case closed(ApplicationSnapshot)
}
