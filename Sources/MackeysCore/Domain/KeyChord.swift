import Foundation

public struct KeyChord: Codable, Hashable, Sendable {
    public var key: Key
    public var modifiers: Set<KeyModifier>

    public init(key: Key, modifiers: Set<KeyModifier>) {
        self.key = key
        self.modifiers = modifiers
    }

    public init(_ string: String) throws {
        self = try KeyChordParser.parse(string)
    }

    public var rawValue: String {
        (KeyModifier.canonicalOrder.filter { modifiers.contains($0) }.map(\.rawValue) + [key.rawValue])
            .joined(separator: "+")
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let string = try container.decode(String.self)
        self = try KeyChordParser.parse(string)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

public enum KeyModifier: String, CaseIterable, Hashable, Sendable {
    case cmd
    case option
    case ctrl
    case shift

    public static let canonicalOrder: [KeyModifier] = [.cmd, .option, .ctrl, .shift]
}

public enum Key: Hashable, Sendable {
    case character(String)
    case left
    case right
    case up
    case down
    case space
    case `return`
    case escape
    case tab
    case function(Int)

    public var rawValue: String {
        switch self {
        case .character(let character):
            return character
        case .left:
            return "left"
        case .right:
            return "right"
        case .up:
            return "up"
        case .down:
            return "down"
        case .space:
            return "space"
        case .return:
            return "return"
        case .escape:
            return "escape"
        case .tab:
            return "tab"
        case .function(let number):
            return "f\(number)"
        }
    }
}

public enum KeyChordParseError: LocalizedError, Equatable, Sendable {
    case empty
    case missingBaseKey
    case unknownModifier(String)
    case duplicateModifier(String)
    case repeatedKey
    case unsupportedKey(String)

    public var errorDescription: String? {
        switch self {
        case .empty:
            return "Keybinding cannot be empty."
        case .missingBaseKey:
            return "Keybinding is missing a base key."
        case .unknownModifier(let token):
            return "\"\(token)\" is not a supported modifier."
        case .duplicateModifier(let token):
            return "Modifier \"\(token)\" appears more than once."
        case .repeatedKey:
            return "Keybinding can only contain one base key."
        case .unsupportedKey(let token):
            return "\"\(token)\" is not a supported key."
        }
    }
}

public enum KeyChordParser {
    public static func parse(_ string: String) throws -> KeyChord {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw KeyChordParseError.empty
        }

        let tokens = trimmed
            .split(separator: "+", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }

        guard !tokens.contains("") else {
            throw KeyChordParseError.missingBaseKey
        }

        var modifiers = Set<KeyModifier>()
        var baseKey: Key?

        for (index, token) in tokens.enumerated() {
            if let modifier = modifier(for: token) {
                guard baseKey == nil else {
                    throw KeyChordParseError.repeatedKey
                }

                guard modifiers.insert(modifier).inserted else {
                    throw KeyChordParseError.duplicateModifier(token)
                }

                continue
            }

            guard let parsedKey = key(for: token) else {
                if baseKey == nil && index < tokens.index(before: tokens.endIndex) {
                    throw KeyChordParseError.unknownModifier(token)
                }

                throw KeyChordParseError.unsupportedKey(token)
            }

            guard baseKey == nil else {
                throw KeyChordParseError.repeatedKey
            }

            baseKey = parsedKey
        }

        guard let baseKey else {
            throw KeyChordParseError.missingBaseKey
        }

        return KeyChord(key: baseKey, modifiers: modifiers)
    }

    private static func modifier(for token: String) -> KeyModifier? {
        switch token {
        case "cmd", "command":
            return .cmd
        case "option", "alt":
            return .option
        case "ctrl", "control":
            return .ctrl
        case "shift":
            return .shift
        default:
            return nil
        }
    }

    private static func key(for token: String) -> Key? {
        switch token {
        case "left":
            return .left
        case "right":
            return .right
        case "up":
            return .up
        case "down":
            return .down
        case "space":
            return .space
        case "return", "enter":
            return .return
        case "escape", "esc":
            return .escape
        case "tab":
            return .tab
        default:
            if token.count == 1, let scalar = token.unicodeScalars.first, CharacterSet.alphanumerics.contains(scalar) {
                return .character(token)
            }

            if token.first == "f", let number = Int(token.dropFirst()), (1...12).contains(number) {
                return .function(number)
            }

            return nil
        }
    }

}
