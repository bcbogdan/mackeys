import ApplicationServices
import Foundation

@MainActor
public protocol PermissionChecking: AnyObject {
    var isAccessibilityGranted: Bool { get }
    func requestAccessibilityPermission()
}

@MainActor
public final class PermissionService: PermissionChecking {
    public init() {}

    public var isAccessibilityGranted: Bool {
        AXIsProcessTrusted()
    }

    public func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }
}
