import AppKit
import ApplicationServices
import CoreGraphics

@MainActor
final class ActiveWindowTracker: ActiveWindowTracking {
    private let workspace: NSWorkspace
    private var workspaceObserver: NSObjectProtocol?
    private var accessibilityObserver: AXObserver?
    private var observedApplication: AXUIElement?
    private var observedWindow: AXUIElement?
    private var activeApplication: ApplicationSnapshot?
    private var currentWindowID: CGWindowID?
    private var onChange: ((ActiveWindowState) -> Void)?

    init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
    }

    func start(onChange: @escaping (ActiveWindowState) -> Void) {
        stop()
        self.onChange = onChange

        workspaceObserver = workspace.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: workspace,
            queue: .main
        ) { [weak self] notification in
            guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
                    as? NSRunningApplication else { return }

            Task { @MainActor in
                self?.observe(application)
            }
        }

        guard let application = workspace.frontmostApplication else {
            emit(.noActiveApplication)
            return
        }

        observe(application)
    }

    func stop() {
        if let workspaceObserver {
            workspace.notificationCenter.removeObserver(workspaceObserver)
        }

        workspaceObserver = nil
        removeAccessibilityObserver()
        activeApplication = nil
        currentWindowID = nil
        onChange = nil
    }

    fileprivate func handleAccessibilityNotification(_ notification: String) {
        switch notification {
        case kAXFocusedWindowChangedNotification:
            refreshFocusedWindow(resolveWindowID: true)

        case kAXMovedNotification,
             kAXResizedNotification,
             kAXWindowMiniaturizedNotification,
             kAXWindowDeminiaturizedNotification:
            refreshFocusedWindow(resolveWindowID: false)

        case kAXUIElementDestroyedNotification:
            guard let activeApplication else { return }

            observedWindow = nil
            currentWindowID = nil
            emit(.closed(activeApplication))

        default:
            break
        }
    }
}

// MARK: - Observation

private extension ActiveWindowTracker {
    func observe(_ runningApplication: NSRunningApplication) {
        removeAccessibilityObserver()

        guard AXIsProcessTrusted() else {
            emit(.permissionRequired)
            return
        }

        let application = ApplicationSnapshot(
            name: runningApplication.localizedName ?? "알 수 없는 앱",
            bundleIdentifier: runningApplication.bundleIdentifier,
            processIdentifier: runningApplication.processIdentifier
        )
        let applicationElement = AXUIElementCreateApplication(runningApplication.processIdentifier)
        var observer: AXObserver?
        let result = AXObserverCreate(
            runningApplication.processIdentifier,
            activeWindowObserverCallback,
            &observer
        )

        guard result == .success, let observer else {
            activeApplication = application
            emit(.noFocusedWindow(application))
            return
        }

        activeApplication = application
        observedApplication = applicationElement
        accessibilityObserver = observer

        AXObserverAddNotification(
            observer,
            applicationElement,
            kAXFocusedWindowChangedNotification as CFString,
            Unmanaged.passUnretained(self).toOpaque()
        )

        CFRunLoopAddSource(
            CFRunLoopGetMain(),
            AXObserverGetRunLoopSource(observer),
            .commonModes
        )

        refreshFocusedWindow(resolveWindowID: true)
    }

    func refreshFocusedWindow(resolveWindowID: Bool) {
        guard AXIsProcessTrusted() else {
            emit(.permissionRequired)
            return
        }

        guard let activeApplication,
              let observedApplication,
              let window: AXUIElement = copyAttribute(
                  kAXFocusedWindowAttribute as CFString,
                  from: observedApplication
              ) else {
            if let activeApplication {
                emit(.noFocusedWindow(activeApplication))
            } else {
                emit(.noActiveApplication)
            }
            return
        }

        if observedWindow !== window {
            removeWindowNotifications()
            observedWindow = window
            addWindowNotifications(to: window)
        }

        guard let position = pointAttribute(kAXPositionAttribute as CFString, from: window),
              let size = sizeAttribute(kAXSizeAttribute as CFString, from: window) else {
            emit(.noFocusedWindow(activeApplication))
            return
        }

        let frame = CGRect(origin: position, size: size)
        let title: String? = copyAttribute(kAXTitleAttribute as CFString, from: window)
        let isMinimized: Bool = copyAttribute(kAXMinimizedAttribute as CFString, from: window) ?? false

        if resolveWindowID {
            currentWindowID = windowID(
                for: activeApplication.processIdentifier,
                matching: frame
            )
        }

        let snapshot = WindowSnapshot(
            application: activeApplication,
            windowID: currentWindowID,
            title: title,
            frame: frame,
            isMinimized: isMinimized
        )

        emit(isMinimized ? .minimized(snapshot) : .active(snapshot))
    }

    func addWindowNotifications(to window: AXUIElement) {
        guard let accessibilityObserver else { return }

        let notifications = [
            kAXMovedNotification,
            kAXResizedNotification,
            kAXWindowMiniaturizedNotification,
            kAXWindowDeminiaturizedNotification,
            kAXUIElementDestroyedNotification
        ]

        notifications.forEach { notification in
            AXObserverAddNotification(
                accessibilityObserver,
                window,
                notification as CFString,
                Unmanaged.passUnretained(self).toOpaque()
            )
        }
    }

    func removeWindowNotifications() {
        guard let accessibilityObserver, let window = observedWindow else { return }

        let notifications = [
            kAXMovedNotification,
            kAXResizedNotification,
            kAXWindowMiniaturizedNotification,
            kAXWindowDeminiaturizedNotification,
            kAXUIElementDestroyedNotification
        ]

        notifications.forEach { notification in
            AXObserverRemoveNotification(
                accessibilityObserver,
                window,
                notification as CFString
            )
        }

        observedWindow = nil
    }

    func removeAccessibilityObserver() {
        removeWindowNotifications()

        if let accessibilityObserver, let observedApplication {
            AXObserverRemoveNotification(
                accessibilityObserver,
                observedApplication,
                kAXFocusedWindowChangedNotification as CFString
            )
            CFRunLoopRemoveSource(
                CFRunLoopGetMain(),
                AXObserverGetRunLoopSource(accessibilityObserver),
                .commonModes
            )
        }

        accessibilityObserver = nil
        observedApplication = nil
        observedWindow = nil
    }
}

// MARK: - Attribute Reading

private extension ActiveWindowTracker {
    func copyAttribute<Value>(_ attribute: CFString, from element: AXUIElement) -> Value? {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute, &value)

        guard result == .success else { return nil }

        return value as? Value
    }

    func pointAttribute(_ attribute: CFString, from element: AXUIElement) -> CGPoint? {
        guard let value: AXValue = copyAttribute(attribute, from: element),
              AXValueGetType(value) == .cgPoint else { return nil }

        var point = CGPoint.zero
        return AXValueGetValue(value, .cgPoint, &point) ? point : nil
    }

    func sizeAttribute(_ attribute: CFString, from element: AXUIElement) -> CGSize? {
        guard let value: AXValue = copyAttribute(attribute, from: element),
              AXValueGetType(value) == .cgSize else { return nil }

        var size = CGSize.zero
        return AXValueGetValue(value, .cgSize, &size) ? size : nil
    }

    func windowID(for processIdentifier: pid_t, matching frame: CGRect) -> CGWindowID? {
        guard let windowInfo = CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] else { return nil }

        return windowInfo.first { info in
            guard let ownerPID = info[kCGWindowOwnerPID as String] as? Int,
                  ownerPID == Int(processIdentifier),
                  let layer = info[kCGWindowLayer as String] as? Int,
                  layer == 0,
                  let bounds = info[kCGWindowBounds as String] as? [String: NSNumber],
                  let x = bounds["X"]?.doubleValue,
                  let y = bounds["Y"]?.doubleValue,
                  let width = bounds["Width"]?.doubleValue,
                  let height = bounds["Height"]?.doubleValue else { return false }

            let candidateFrame = CGRect(x: x, y: y, width: width, height: height)

            return candidateFrame.isApproximatelyEqual(to: frame)
        }
        .flatMap { info in
            (info[kCGWindowNumber as String] as? NSNumber)?.uint32Value
        }
    }

    func emit(_ state: ActiveWindowState) {
        onChange?(state)
    }
}

private extension CGRect {
    func isApproximatelyEqual(to other: CGRect, tolerance: CGFloat = 2) -> Bool {
        abs(minX - other.minX) <= tolerance
            && abs(minY - other.minY) <= tolerance
            && abs(width - other.width) <= tolerance
            && abs(height - other.height) <= tolerance
    }
}

private func activeWindowObserverCallback(
    _ observer: AXObserver,
    _ element: AXUIElement,
    _ notification: CFString,
    _ reference: UnsafeMutableRawPointer?
) {
    guard let reference else { return }

    let tracker = Unmanaged<ActiveWindowTracker>.fromOpaque(reference).takeUnretainedValue()
    let notificationName = notification as String

    Task { @MainActor in
        tracker.handleAccessibilityNotification(notificationName)
    }
}
