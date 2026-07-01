import Combine
import Foundation

@MainActor
public protocol HotkeyBackend: AnyObject {
    var onHotkeyPressed: ((KeyChord) -> Void)? { get set }

    func register(_ keyChord: KeyChord, id: UInt32) throws
    func unregister(_ keyChord: KeyChord) throws
}

public struct HotkeyRegistrationDiff: Equatable, Sendable {
    public var toRegister: Set<KeyChord>
    public var toUnregister: Set<KeyChord>
    public var unchanged: Set<KeyChord>

    public init(toRegister: Set<KeyChord>, toUnregister: Set<KeyChord>, unchanged: Set<KeyChord>) {
        self.toRegister = toRegister
        self.toUnregister = toUnregister
        self.unchanged = unchanged
    }

    public static func calculate(current: Set<KeyChord>, next: Set<KeyChord>) -> HotkeyRegistrationDiff {
        HotkeyRegistrationDiff(
            toRegister: next.subtracting(current),
            toUnregister: current.subtracting(next),
            unchanged: current.intersection(next)
        )
    }
}

public struct HotkeyRegistrationFailure: Equatable, Identifiable, Sendable {
    public var id: String { keyChord.rawValue }
    public var keyChord: KeyChord
    public var message: String

    public init(keyChord: KeyChord, message: String) {
        self.keyChord = keyChord
        self.message = message
    }
}

@MainActor
public final class HotkeyRegistry: ObservableObject {
    @Published public private(set) var registeredKeyChords: Set<KeyChord> = []
    @Published public private(set) var registrationFailures: [HotkeyRegistrationFailure] = []

    private let backend: HotkeyBackend
    private var nextHotkeyID: UInt32 = 1

    public var onHotkeyPressed: ((KeyChord) -> Void)?

    public init(backend: HotkeyBackend) {
        self.backend = backend
        self.backend.onHotkeyPressed = { [weak self] keyChord in
            self?.onHotkeyPressed?(keyChord)
        }
    }

    public func refreshRegistrations(nextKeyChords: Set<KeyChord>) {
        let diff = HotkeyRegistrationDiff.calculate(current: registeredKeyChords, next: nextKeyChords)

        for keyChord in diff.toUnregister {
            do {
                try backend.unregister(keyChord)
                registeredKeyChords.remove(keyChord)
                registrationFailures.removeAll { $0.keyChord == keyChord }
            } catch {
                recordFailure(for: keyChord, error: error)
            }
        }

        for keyChord in diff.toRegister {
            do {
                try backend.register(keyChord, id: nextHotkeyID)
                nextHotkeyID += 1
                registeredKeyChords.insert(keyChord)
                registrationFailures.removeAll { $0.keyChord == keyChord }
            } catch {
                recordFailure(for: keyChord, error: error)
            }
        }
    }

    private func recordFailure(for keyChord: KeyChord, error: Error) {
        registrationFailures.removeAll { $0.keyChord == keyChord }
        registrationFailures.append(HotkeyRegistrationFailure(keyChord: keyChord, message: error.localizedDescription))
    }
}
