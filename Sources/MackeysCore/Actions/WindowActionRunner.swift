import ApplicationServices
import AppKit
import Foundation

@MainActor
public protocol WindowManaging: AnyObject {
    func perform(_ action: WindowAction) throws
}

@MainActor
public final class WindowActionRunner: WindowManaging {
    private let permissionService: PermissionChecking

    public init(permissionService: PermissionChecking) {
        self.permissionService = permissionService
    }

    public func perform(_ action: WindowAction) throws {
        guard permissionService.isAccessibilityGranted else {
            permissionService.requestAccessibilityPermission()
            throw WindowActionError.accessibilityPermissionMissing
        }

        guard let window = focusedWindow() else {
            throw WindowActionError.noFocusedWindow
        }

        if action == .minimize {
            try setMinimized(true, for: window)
            return
        }

        let currentFrame = try frame(of: window)
        let visibleFrame = try screenFrame(containing: currentFrame).visibleFrame
        let targetFrame = WindowFrameCalculator.frame(for: action, visibleFrame: visibleFrame)
        try setFrame(targetFrame, for: window)
    }

    private func focusedWindow() -> AXUIElement? {
        guard let app = NSWorkspace.shared.frontmostApplication else {
            return nil
        }

        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appElement, kAXFocusedWindowAttribute as CFString, &value)
        guard result == .success else {
            return nil
        }

        return value.map { unsafeBitCast($0, to: AXUIElement.self) }
    }

    private func frame(of window: AXUIElement) throws -> CGRect {
        var positionValue: CFTypeRef?
        var sizeValue: CFTypeRef?

        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue) == .success,
              let positionValue,
              let sizeValue else {
            throw WindowActionError.couldNotReadWindowFrame
        }

        var position = CGPoint.zero
        var size = CGSize.zero
        AXValueGetValue(positionValue as! AXValue, .cgPoint, &position)
        AXValueGetValue(sizeValue as! AXValue, .cgSize, &size)

        return CGRect(origin: position, size: size)
    }

    private func setFrame(_ frame: CGRect, for window: AXUIElement) throws {
        var origin = frame.origin
        var size = frame.size
        guard let position = AXValueCreate(.cgPoint, &origin),
              let sizeValue = AXValueCreate(.cgSize, &size) else {
            throw WindowActionError.couldNotSetWindowFrame
        }

        guard AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, position) == .success,
              AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue) == .success else {
            throw WindowActionError.couldNotSetWindowFrame
        }
    }

    private func setMinimized(_ minimized: Bool, for window: AXUIElement) throws {
        let value = minimized as CFBoolean
        guard AXUIElementSetAttributeValue(window, kAXMinimizedAttribute as CFString, value) == .success else {
            throw WindowActionError.couldNotMinimizeWindow
        }
    }

    private func screenFrame(containing windowFrame: CGRect) throws -> NSScreen {
        let center = CGPoint(x: windowFrame.midX, y: windowFrame.midY)
        if let screen = NSScreen.screens.first(where: { $0.frame.contains(center) }) {
            return screen
        }

        if let mainScreen = NSScreen.main {
            return mainScreen
        }

        throw WindowActionError.noAvailableScreen
    }
}

public enum WindowFrameCalculator {
    public static func frame(for action: WindowAction, visibleFrame: CGRect) -> CGRect {
        switch action {
        case .maximize:
            return visibleFrame
        case .minimize:
            return visibleFrame
        case .leftHalf:
            return CGRect(x: visibleFrame.minX, y: visibleFrame.minY, width: visibleFrame.width / 2, height: visibleFrame.height)
        case .rightHalf:
            return CGRect(x: visibleFrame.midX, y: visibleFrame.minY, width: visibleFrame.width / 2, height: visibleFrame.height)
        case .topHalf:
            return CGRect(x: visibleFrame.minX, y: visibleFrame.midY, width: visibleFrame.width, height: visibleFrame.height / 2)
        case .bottomHalf:
            return CGRect(x: visibleFrame.minX, y: visibleFrame.minY, width: visibleFrame.width, height: visibleFrame.height / 2)
        case .center:
            let width = visibleFrame.width * 0.7
            let height = visibleFrame.height * 0.7
            return CGRect(
                x: visibleFrame.midX - width / 2,
                y: visibleFrame.midY - height / 2,
                width: width,
                height: height
            )
        }
    }
}

public enum WindowActionError: LocalizedError, Equatable, Sendable {
    case accessibilityPermissionMissing
    case noFocusedWindow
    case couldNotReadWindowFrame
    case couldNotSetWindowFrame
    case couldNotMinimizeWindow
    case noAvailableScreen

    public var errorDescription: String? {
        switch self {
        case .accessibilityPermissionMissing:
            return "Accessibility permission is required for window actions."
        case .noFocusedWindow:
            return "No focused window is available for the window action."
        case .couldNotReadWindowFrame:
            return "Could not read the focused window frame."
        case .couldNotSetWindowFrame:
            return "Could not move or resize the focused window."
        case .couldNotMinimizeWindow:
            return "Could not minimize the focused window."
        case .noAvailableScreen:
            return "No screen is available for the window action."
        }
    }
}
