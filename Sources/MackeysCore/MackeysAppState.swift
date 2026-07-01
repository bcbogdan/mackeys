import Combine
import Foundation

@MainActor
public final class MackeysAppState: ObservableObject {
    @Published public private(set) var shortcuts: [ShortcutSummary]
    @Published public private(set) var statusMessage: String?
    @Published public private(set) var configErrorMessage: String?
    @Published public private(set) var configPath: String?
    @Published public private(set) var activeBundleID: String?

    private let configStore: ConfigFileStore?
    private var lastValidConfig: MackeysConfig

    public convenience init(shortcuts: [ShortcutSummary] = []) {
        self.init(configStore: nil, initialShortcuts: shortcuts)
    }

    public convenience init(configStore: ConfigFileStore?) {
        self.init(configStore: configStore, initialShortcuts: [])
        reloadConfig()
    }

    private init(configStore: ConfigFileStore?, initialShortcuts: [ShortcutSummary]) {
        self.configStore = configStore
        self.configPath = configStore?.configURL.path
        self.activeBundleID = nil
        self.lastValidConfig = .defaultConfig
        self.shortcuts = initialShortcuts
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

    public func reloadConfig() {
        guard let configStore else {
            return
        }

        do {
            let config = try configStore.load()
            apply(config)
            configErrorMessage = nil
            statusMessage = "Config loaded."
        } catch {
            configErrorMessage = error.localizedDescription
            statusMessage = "Config could not be loaded."
        }
    }

    public func saveConfig(_ config: MackeysConfig) throws {
        guard let configStore else {
            return
        }

        try configStore.save(config)
        apply(config)
        configErrorMessage = nil
        statusMessage = "Config saved."
    }

    public func activeApplicationDidChange(to bundleID: String?) {
        activeBundleID = bundleID
    }

    private func apply(_ config: MackeysConfig) {
        lastValidConfig = config
        shortcuts = config.shortcuts.map(ShortcutSummary.init(rule:))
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

    public init(rule: ShortcutRule) {
        self.init(
            id: rule.id,
            keys: rule.keys.rawValue,
            actionDescription: rule.action.summaryDescription,
            scopeDescription: rule.scope.summaryDescription,
            isEnabled: rule.enabled
        )
    }
}

private extension ShortcutAction {
    var summaryDescription: String {
        switch self {
        case .openApp(let bundleID):
            return "Open \(bundleID)"
        case .window(let action):
            return "Window: \(action.rawValue)"
        case .system(let action):
            return "System: \(action.rawValue)"
        }
    }
}

private extension ShortcutScope {
    var summaryDescription: String {
        switch self {
        case .global(let exceptApps):
            guard !exceptApps.isEmpty else {
                return "Global"
            }

            return "Global except \(exceptApps.joined(separator: ", "))"
        case .app(let apps):
            return "Apps: \(apps.joined(separator: ", "))"
        }
    }
}
