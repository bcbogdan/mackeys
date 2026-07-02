import Combine
import Foundation

@MainActor
public final class MackeysAppState: ObservableObject {
    @Published public private(set) var shortcuts: [ShortcutSummary]
    @Published public private(set) var statusMessage: String?
    @Published public private(set) var configErrorMessage: String?
    @Published public private(set) var configPath: String?
    @Published public private(set) var activeBundleID: String?
    @Published public private(set) var hotkeyRegistrationFailures: [HotkeyRegistrationFailure]
    @Published public private(set) var actionErrorMessage: String?
    @Published public private(set) var isAccessibilityPermissionGranted: Bool

    private let configStore: ConfigFileStore?
    private let hotkeyRegistry: HotkeyRegistry?
    private let actionRunner: ActionRunner?
    private let permissionService: PermissionChecking?
    private let configFileWatcher: ConfigFileWatcher?
    private var lastValidConfig: MackeysConfig
    private var cancellables: Set<AnyCancellable> = []

    public convenience init(shortcuts: [ShortcutSummary] = []) {
        self.init(
            configStore: nil,
            hotkeyRegistry: nil,
            actionRunner: nil,
            permissionService: nil,
            configFileWatcher: nil,
            initialShortcuts: shortcuts
        )
    }

    public convenience init(
        configStore: ConfigFileStore?,
        hotkeyRegistry: HotkeyRegistry? = nil,
        actionRunner: ActionRunner? = nil,
        permissionService: PermissionChecking? = nil,
        configFileWatcher: ConfigFileWatcher? = nil
    ) {
        self.init(
            configStore: configStore,
            hotkeyRegistry: hotkeyRegistry,
            actionRunner: actionRunner,
            permissionService: permissionService,
            configFileWatcher: configFileWatcher,
            initialShortcuts: []
        )
        reloadConfig()
        startWatchingConfig()
    }

    private init(
        configStore: ConfigFileStore?,
        hotkeyRegistry: HotkeyRegistry?,
        actionRunner: ActionRunner?,
        permissionService: PermissionChecking?,
        configFileWatcher: ConfigFileWatcher?,
        initialShortcuts: [ShortcutSummary]
    ) {
        self.configStore = configStore
        self.hotkeyRegistry = hotkeyRegistry
        self.actionRunner = actionRunner
        self.permissionService = permissionService
        self.configFileWatcher = configFileWatcher
        self.configPath = configStore?.configURL.path
        self.activeBundleID = nil
        self.hotkeyRegistrationFailures = []
        self.actionErrorMessage = nil
        self.isAccessibilityPermissionGranted = permissionService?.isAccessibilityGranted ?? false
        self.lastValidConfig = .defaultConfig
        self.shortcuts = initialShortcuts

        hotkeyRegistry?.onHotkeyPressed = { [weak self] keyChord in
            self?.hotkeyWasPressed(keyChord)
        }

        hotkeyRegistry?.$registrationFailures
            .sink { [weak self] failures in
                self?.hotkeyRegistrationFailures = failures
            }
            .store(in: &cancellables)
    }

    public var hasShortcuts: Bool {
        !shortcuts.isEmpty
    }

    public var shortcutRules: [ShortcutRule] {
        lastValidConfig.shortcuts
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

    public func saveShortcut(_ shortcut: ShortcutRule, replacingID: String? = nil) throws {
        var config = lastValidConfig

        if let replacingID, let index = config.shortcuts.firstIndex(where: { $0.id == replacingID }) {
            config.shortcuts[index] = shortcut
        } else {
            config.shortcuts.append(shortcut)
        }

        try saveConfig(config)
    }

    public func deleteShortcut(id: String) throws {
        var config = lastValidConfig
        config.shortcuts.removeAll { $0.id == id }
        try saveConfig(config)
    }

    public func setShortcutEnabled(id: String, isEnabled: Bool) throws {
        var config = lastValidConfig
        guard let index = config.shortcuts.firstIndex(where: { $0.id == id }) else {
            return
        }

        config.shortcuts[index].enabled = isEnabled
        try saveConfig(config)
    }

    public func presentEditorError(_ error: Error) {
        actionErrorMessage = error.localizedDescription
        statusMessage = "Shortcut edit failed."
    }

    public func activeApplicationDidChange(to bundleID: String?) {
        activeBundleID = bundleID
        refreshPermissionState()
        refreshHotkeyRegistrations()
    }

    public func refreshPermissionState() {
        isAccessibilityPermissionGranted = permissionService?.isAccessibilityGranted ?? false
    }

    public func requestAccessibilityPermission() {
        permissionService?.requestAccessibilityPermission()
        refreshPermissionState()
    }

    private func apply(_ config: MackeysConfig) {
        lastValidConfig = config
        shortcuts = config.shortcuts.map(ShortcutSummary.init(rule:))
        refreshHotkeyRegistrations()
    }

    private func refreshHotkeyRegistrations() {
        guard let hotkeyRegistry else {
            return
        }

        let resolver = ShortcutResolver(config: lastValidConfig)
        hotkeyRegistry.refreshRegistrations(nextKeyChords: resolver.activeKeyChords(for: activeBundleID))
    }

    private func hotkeyWasPressed(_ keyChord: KeyChord) {
        let resolver = ShortcutResolver(config: lastValidConfig)
        guard let rule = resolver.rule(toExecuteFor: keyChord, activeBundleID: activeBundleID) else {
            statusMessage = "No active rule for \(keyChord.rawValue)."
            return
        }

        do {
            try actionRunner?.run(rule.action)
            refreshPermissionState()
            actionErrorMessage = nil
            statusMessage = "Shortcut \"\(rule.id)\" executed."
        } catch {
            refreshPermissionState()
            actionErrorMessage = error.localizedDescription
            statusMessage = "Shortcut \"\(rule.id)\" failed."
        }
    }

    private func startWatchingConfig() {
        configFileWatcher?.start { [weak self] in
            self?.reloadConfig()
        }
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
