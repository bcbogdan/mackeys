import Carbon
import Foundation

@MainActor
public final class CarbonHotkeyBackend: HotkeyBackend {
    public var onHotkeyPressed: ((KeyChord) -> Void)?

    private var registeredHotkeys: [KeyChord: EventHotKeyRef] = [:]
    private var hotkeyIDs: [UInt32: KeyChord] = [:]
    private var eventHandler: EventHandlerRef?

    public init() {
        CarbonHotkeyBackend.current = self
        installEventHandler()
    }

    deinit {
        for hotkeyRef in registeredHotkeys.values {
            UnregisterEventHotKey(hotkeyRef)
        }

        if let eventHandler {
            RemoveEventHandler(eventHandler)
        }

        if CarbonHotkeyBackend.current === self {
            CarbonHotkeyBackend.current = nil
        }
    }

    public func register(_ keyChord: KeyChord, id: UInt32) throws {
        guard registeredHotkeys[keyChord] == nil else {
            return
        }

        let keyCode = try CarbonKeyCodeMapper.keyCode(for: keyChord.key)
        let modifiers = CarbonKeyCodeMapper.modifierFlags(for: keyChord.modifiers)
        let hotkeyID = EventHotKeyID(signature: CarbonHotkeyBackend.signature, id: id)
        var hotkeyRef: EventHotKeyRef?
        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotkeyID,
            GetApplicationEventTarget(),
            0,
            &hotkeyRef
        )

        guard status == noErr, let hotkeyRef else {
            throw HotkeyRegistryError.registrationFailed(keyChord.rawValue, status)
        }

        registeredHotkeys[keyChord] = hotkeyRef
        hotkeyIDs[id] = keyChord
    }

    public func unregister(_ keyChord: KeyChord) throws {
        guard let hotkeyRef = registeredHotkeys.removeValue(forKey: keyChord) else {
            return
        }

        let status = UnregisterEventHotKey(hotkeyRef)
        hotkeyIDs = hotkeyIDs.filter { $0.value != keyChord }

        guard status == noErr else {
            throw HotkeyRegistryError.unregistrationFailed(keyChord.rawValue, status)
        }
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, _ in
                CarbonHotkeyBackend.handleHotkeyEvent(event)
                return noErr
            },
            1,
            &eventType,
            nil,
            &eventHandler
        )
    }

    private static func handleHotkeyEvent(_ event: EventRef?) {
        guard let event, let current else {
            return
        }

        var hotkeyID = EventHotKeyID()
        let status = GetEventParameter(
            event,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            nil,
            MemoryLayout<EventHotKeyID>.size,
            nil,
            &hotkeyID
        )

        guard status == noErr, let keyChord = current.hotkeyIDs[hotkeyID.id] else {
            return
        }

        current.onHotkeyPressed?(keyChord)
    }

    nonisolated(unsafe) private static weak var current: CarbonHotkeyBackend?
    private static let signature: OSType = 0x4D4B5953
}

private enum CarbonKeyCodeMapper {
    static func keyCode(for key: Key) throws -> UInt32 {
        switch key {
        case .character(let character):
            guard let keyCode = characterKeyCodes[character] else {
                throw HotkeyRegistryError.unsupportedKey(key.rawValue)
            }

            return keyCode
        case .left:
            return UInt32(kVK_LeftArrow)
        case .right:
            return UInt32(kVK_RightArrow)
        case .up:
            return UInt32(kVK_UpArrow)
        case .down:
            return UInt32(kVK_DownArrow)
        case .space:
            return UInt32(kVK_Space)
        case .return:
            return UInt32(kVK_Return)
        case .escape:
            return UInt32(kVK_Escape)
        case .tab:
            return UInt32(kVK_Tab)
        case .function(let number):
            guard let keyCode = functionKeyCodes[number] else {
                throw HotkeyRegistryError.unsupportedKey(key.rawValue)
            }

            return keyCode
        }
    }

    static func modifierFlags(for modifiers: Set<KeyModifier>) -> UInt32 {
        modifiers.reduce(UInt32(0)) { flags, modifier in
            switch modifier {
            case .cmd:
                return flags | UInt32(cmdKey)
            case .option:
                return flags | UInt32(optionKey)
            case .ctrl:
                return flags | UInt32(controlKey)
            case .shift:
                return flags | UInt32(shiftKey)
            }
        }
    }

    private static let characterKeyCodes: [String: UInt32] = [
        "a": UInt32(kVK_ANSI_A),
        "b": UInt32(kVK_ANSI_B),
        "c": UInt32(kVK_ANSI_C),
        "d": UInt32(kVK_ANSI_D),
        "e": UInt32(kVK_ANSI_E),
        "f": UInt32(kVK_ANSI_F),
        "g": UInt32(kVK_ANSI_G),
        "h": UInt32(kVK_ANSI_H),
        "i": UInt32(kVK_ANSI_I),
        "j": UInt32(kVK_ANSI_J),
        "k": UInt32(kVK_ANSI_K),
        "l": UInt32(kVK_ANSI_L),
        "m": UInt32(kVK_ANSI_M),
        "n": UInt32(kVK_ANSI_N),
        "o": UInt32(kVK_ANSI_O),
        "p": UInt32(kVK_ANSI_P),
        "q": UInt32(kVK_ANSI_Q),
        "r": UInt32(kVK_ANSI_R),
        "s": UInt32(kVK_ANSI_S),
        "t": UInt32(kVK_ANSI_T),
        "u": UInt32(kVK_ANSI_U),
        "v": UInt32(kVK_ANSI_V),
        "w": UInt32(kVK_ANSI_W),
        "x": UInt32(kVK_ANSI_X),
        "y": UInt32(kVK_ANSI_Y),
        "z": UInt32(kVK_ANSI_Z),
        "0": UInt32(kVK_ANSI_0),
        "1": UInt32(kVK_ANSI_1),
        "2": UInt32(kVK_ANSI_2),
        "3": UInt32(kVK_ANSI_3),
        "4": UInt32(kVK_ANSI_4),
        "5": UInt32(kVK_ANSI_5),
        "6": UInt32(kVK_ANSI_6),
        "7": UInt32(kVK_ANSI_7),
        "8": UInt32(kVK_ANSI_8),
        "9": UInt32(kVK_ANSI_9)
    ]

    private static let functionKeyCodes: [Int: UInt32] = [
        1: UInt32(kVK_F1),
        2: UInt32(kVK_F2),
        3: UInt32(kVK_F3),
        4: UInt32(kVK_F4),
        5: UInt32(kVK_F5),
        6: UInt32(kVK_F6),
        7: UInt32(kVK_F7),
        8: UInt32(kVK_F8),
        9: UInt32(kVK_F9),
        10: UInt32(kVK_F10),
        11: UInt32(kVK_F11),
        12: UInt32(kVK_F12)
    ]
}

public enum HotkeyRegistryError: LocalizedError, Equatable, Sendable {
    case unsupportedKey(String)
    case registrationFailed(String, OSStatus)
    case unregistrationFailed(String, OSStatus)

    public var errorDescription: String? {
        switch self {
        case .unsupportedKey(let key):
            return "Key \"\(key)\" cannot be registered as a Carbon hotkey."
        case .registrationFailed(let keyChord, let status):
            return "Could not register \"\(keyChord)\". OSStatus: \(status)."
        case .unregistrationFailed(let keyChord, let status):
            return "Could not unregister \"\(keyChord)\". OSStatus: \(status)."
        }
    }
}
