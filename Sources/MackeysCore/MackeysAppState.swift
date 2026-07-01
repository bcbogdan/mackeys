import Foundation

@MainActor
public final class MackeysAppState: ObservableObject {
    @Published public private(set) var shortcuts: [ShortcutSummary]
    @Published public private(set) var statusMessage: String?

    public init(shortcuts: [ShortcutSummary] = []) {
        self.shortcuts = shortcuts
    }

    public var hasShortcuts: Bool {
        !shortcuts.isEmpty
    }

    public func beginAddingShortcut() {
        statusMessage = "Shortcut editing will be added in a later phase."
    }

    public func clearStatusMessage() {
        statusMessage = nil
    }
}

public struct ShortcutSummary: Identifiable, Equatable, Sendable {
    public var id: String
    public var keys: String
    public var actionDescription: String
    public var scopeDescription: String
    public var isEnabled: Bool

    public init(
        id: String,
        keys: String,
        actionDescription: String,
        scopeDescription: String,
        isEnabled: Bool
    ) {
        self.id = id
        self.keys = keys
        self.actionDescription = actionDescription
        self.scopeDescription = scopeDescription
        self.isEnabled = isEnabled
    }
}
