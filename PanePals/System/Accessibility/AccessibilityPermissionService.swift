import ApplicationServices

protocol AccessibilityPermissionChecking {
    func authorizationStatus(prompt: Bool) -> PermissionState
}

struct AccessibilityPermissionService: AccessibilityPermissionChecking {
    func authorizationStatus(prompt: Bool = false) -> PermissionState {
        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt
        ] as CFDictionary

        return AXIsProcessTrustedWithOptions(options) ? .authorized : .denied
    }
}
