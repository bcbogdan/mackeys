import AppKit
import Foundation

@MainActor
public protocol AppOpening: AnyObject {
    func openApplication(bundleID: String) throws
}

@MainActor
public struct ActionRunner {
    private let appOpener: AppOpening
    private let windowManager: WindowManaging?

    public init(appOpener: AppOpening, windowManager: WindowManaging? = nil) {
        self.appOpener = appOpener
        self.windowManager = windowManager
    }

    public func run(_ action: ShortcutAction) throws {
        switch action {
        case .openApp(let bundleID):
            try appOpener.openApplication(bundleID: bundleID)
        case .window(let action):
            guard let windowManager else {
                throw ActionRunnerError.unsupportedAction("Window actions are not available.")
            }

            try windowManager.perform(action)
        case .system(let action):
            throw ActionRunnerError.unsupportedAction("System action \"\(action.rawValue)\" is not implemented yet.")
        }
    }
}

@MainActor
public final class OpenAppActionRunner: AppOpening {
    private let workspace: NSWorkspace

    public init(workspace: NSWorkspace = .shared) {
        self.workspace = workspace
    }

    public func openApplication(bundleID: String) throws {
        guard let appURL = workspace.urlForApplication(withBundleIdentifier: bundleID) else {
            throw ActionRunnerError.appNotFound(bundleID)
        }

        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        workspace.openApplication(at: appURL, configuration: configuration)
    }
}

public enum ActionRunnerError: LocalizedError, Equatable, Sendable {
    case appNotFound(String)
    case unsupportedAction(String)

    public var errorDescription: String? {
        switch self {
        case .appNotFound(let bundleID):
            return "App with bundle ID \"\(bundleID)\" was not found."
        case .unsupportedAction(let message):
            return message
        }
    }
}
