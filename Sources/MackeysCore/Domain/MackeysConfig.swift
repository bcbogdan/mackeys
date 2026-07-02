import Foundation

public struct MackeysConfig: Codable, Equatable, Sendable {
    public var version: Int
    public var shortcuts: [ShortcutRule]

    public init(version: Int, shortcuts: [ShortcutRule]) {
        self.version = version
        self.shortcuts = shortcuts
    }

    public static let defaultConfig = MackeysConfig(version: 1, shortcuts: [])
}

public struct ShortcutRule: Equatable, Identifiable, Sendable {
    public var id: String
    public var enabled: Bool
    public var keys: KeyChord
    public var scope: ShortcutScope
    public var action: ShortcutAction

    public init(
        id: String,
        enabled: Bool,
        keys: KeyChord,
        scope: ShortcutScope,
        action: ShortcutAction
    ) {
        self.id = id
        self.enabled = enabled
        self.keys = keys
        self.scope = scope
        self.action = action
    }
}

extension ShortcutRule: Codable {
    private enum CodingKeys: String, CodingKey {
        case id
        case enabled
        case keys
        case scope
        case action
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        enabled = try container.decode(Bool.self, forKey: .enabled)
        let keyString = try container.decode(String.self, forKey: .keys)

        do {
            keys = try KeyChord(keyString)
        } catch {
            throw ConfigError.invalidKeybinding(id)
        }

        scope = try container.decode(ShortcutScope.self, forKey: .scope)
        action = try container.decode(ShortcutAction.self, forKey: .action)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(enabled, forKey: .enabled)
        try container.encode(keys.rawValue, forKey: .keys)
        try container.encode(scope, forKey: .scope)
        try container.encode(action, forKey: .action)
    }
}

public enum ShortcutScope: Equatable, Sendable {
    case global(exceptApps: [String])
    case app(apps: [String])
}

extension ShortcutScope: Codable {
    private enum CodingKeys: String, CodingKey {
        case type
        case exceptApps
        case apps
    }

    private enum ScopeType: String, Codable {
        case global
        case app
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(ScopeType.self, forKey: .type)

        switch type {
        case .global:
            self = .global(exceptApps: try container.decodeIfPresent([String].self, forKey: .exceptApps) ?? [])
        case .app:
            self = .app(apps: try container.decodeIfPresent([String].self, forKey: .apps) ?? [])
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .global(let exceptApps):
            try container.encode(ScopeType.global, forKey: .type)
            try container.encode(exceptApps, forKey: .exceptApps)
        case .app(let apps):
            try container.encode(ScopeType.app, forKey: .type)
            try container.encode(apps, forKey: .apps)
        }
    }
}

public enum ShortcutAction: Equatable, Sendable {
    case openApp(bundleId: String)
    case window(WindowAction)
    case system(SystemAction)
}

extension ShortcutAction: Codable {
    private enum CodingKeys: String, CodingKey {
        case type
        case bundleId
        case name
    }

    private enum ActionType: String, Codable {
        case openApp
        case window
        case system
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(ActionType.self, forKey: .type)

        switch type {
        case .openApp:
            self = .openApp(bundleId: try container.decode(String.self, forKey: .bundleId))
        case .window:
            self = .window(try container.decode(WindowAction.self, forKey: .name))
        case .system:
            self = .system(try container.decode(SystemAction.self, forKey: .name))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .openApp(let bundleId):
            try container.encode(ActionType.openApp, forKey: .type)
            try container.encode(bundleId, forKey: .bundleId)
        case .window(let action):
            try container.encode(ActionType.window, forKey: .type)
            try container.encode(action, forKey: .name)
        case .system(let action):
            try container.encode(ActionType.system, forKey: .type)
            try container.encode(action, forKey: .name)
        }
    }
}

public enum WindowAction: String, Codable, Equatable, CaseIterable, Sendable {
    case maximize
    case minimize
    case leftHalf
    case rightHalf
    case topHalf
    case bottomHalf
    case center
}

public enum SystemAction: String, Codable, Equatable, CaseIterable, Sendable {
    case screenshot
}
