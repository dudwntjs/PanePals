import Foundation

@MainActor
protocol ActiveWindowTracking: AnyObject {
    func start(onChange: @escaping (ActiveWindowState) -> Void)
    func stop()
}
