import Foundation

public struct ConfigValidator: Sendable {
    public init() {}

    public func validate(_ config: MackeysConfig) throws {
        guard config.version == 1 else {
            throw ConfigError.unsupportedVersion(config.version)
        }

        var seenIDs = Set<String>()

        for shortcut in config.shortcuts {
            let id = shortcut.id.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !id.isEmpty else {
                throw ConfigError.emptyShortcutID
            }

            guard seenIDs.insert(shortcut.id).inserted else {
                throw ConfigError.duplicateShortcutID(shortcut.id)
            }

            guard !shortcut.keys.rawValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ConfigError.invalidKeybinding(shortcut.id)
            }

            try validate(scope: shortcut.scope, shortcutID: shortcut.id)
            try validate(action: shortcut.action, shortcutID: shortcut.id)
        }
    }

    private func validate(scope: ShortcutScope, shortcutID: String) throws {
        switch scope {
        case .global:
            return
        case .app(let apps):
            guard !apps.isEmpty else {
                throw ConfigError.emptyAppScope(shortcutID)
            }
        }
    }

    private func validate(action: ShortcutAction, shortcutID: String) throws {
        switch action {
        case .openApp(let bundleID):
            guard !bundleID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw ConfigError.invalidAction(shortcutID)
            }
        case .window, .system:
            return
        }
    }
}

public enum ConfigError: LocalizedError, Equatable, Sendable {
    case invalidJSON(String)
    case unsupportedVersion(Int)
    case emptyShortcutID
    case duplicateShortcutID(String)
    case invalidKeybinding(String)
    case emptyAppScope(String)
    case invalidAction(String)

    public var errorDescription: String? {
        switch self {
        case .invalidJSON(let details):
            return "Config JSON is invalid: \(details)"
        case .unsupportedVersion(let version):
            return "Config version \(version) is not supported."
        case .emptyShortcutID:
            return "Shortcut IDs cannot be empty."
        case .duplicateShortcutID(let id):
            return "Shortcut ID \"\(id)\" is used more than once."
        case .invalidKeybinding(let id):
            return "Shortcut \"\(id)\" has an invalid keybinding."
        case .emptyAppScope(let id):
            return "Shortcut \"\(id)\" has app scope but no apps."
        case .invalidAction(let id):
            return "Shortcut \"\(id)\" has an invalid action."
        }
    }
}
