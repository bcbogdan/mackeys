import AppKit
import Carbon.HIToolbox
import MackeysCore

enum KeyDisplay {
    static func parts(for keyChord: KeyChord) -> [String] {
        KeyModifier.canonicalOrder.filter { keyChord.modifiers.contains($0) }.map(symbol(for:)) + [symbol(for: keyChord.key)]
    }

    static func string(for keyChord: KeyChord) -> String {
        parts(for: keyChord).joined(separator: "+")
    }

    static func symbol(for modifier: KeyModifier) -> String {
        switch modifier {
        case .cmd:
            return "⌘"
        case .option:
            return "⌥"
        case .ctrl:
            return "⌃"
        case .shift:
            return "⇧"
        }
    }

    static func symbol(for key: Key) -> String {
        switch key {
        case .character(let character):
            return character.uppercased()
        case .left:
            return "←"
        case .right:
            return "→"
        case .up:
            return "↑"
        case .down:
            return "↓"
        case .space:
            return "Space"
        case .return:
            return "Return"
        case .escape:
            return "Esc"
        case .tab:
            return "Tab"
        case .function(let number):
            return "F\(number)"
        }
    }
}

extension KeyChord {
    init?(event: NSEvent) {
        var modifiers = Set<KeyModifier>()
        if event.modifierFlags.contains(.command) { modifiers.insert(.cmd) }
        if event.modifierFlags.contains(.option) { modifiers.insert(.option) }
        if event.modifierFlags.contains(.control) { modifiers.insert(.ctrl) }
        if event.modifierFlags.contains(.shift) { modifiers.insert(.shift) }

        guard let key = Key(event: event) else {
            return nil
        }

        self.init(key: key, modifiers: modifiers)
    }
}

private extension Key {
    init?(event: NSEvent) {
        switch Int(event.keyCode) {
        case kVK_LeftArrow:
            self = .left
        case kVK_RightArrow:
            self = .right
        case kVK_UpArrow:
            self = .up
        case kVK_DownArrow:
            self = .down
        case kVK_Space:
            self = .space
        case kVK_Return:
            self = .return
        case kVK_Escape:
            self = .escape
        case kVK_Tab:
            self = .tab
        case kVK_F1:
            self = .function(1)
        case kVK_F2:
            self = .function(2)
        case kVK_F3:
            self = .function(3)
        case kVK_F4:
            self = .function(4)
        case kVK_F5:
            self = .function(5)
        case kVK_F6:
            self = .function(6)
        case kVK_F7:
            self = .function(7)
        case kVK_F8:
            self = .function(8)
        case kVK_F9:
            self = .function(9)
        case kVK_F10:
            self = .function(10)
        case kVK_F11:
            self = .function(11)
        case kVK_F12:
            self = .function(12)
        default:
            guard let character = event.charactersIgnoringModifiers?.lowercased(),
                  character.count == 1,
                  let scalar = character.unicodeScalars.first,
                  CharacterSet.alphanumerics.contains(scalar) else {
                return nil
            }

            self = .character(character)
        }
    }
}
