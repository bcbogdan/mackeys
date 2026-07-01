import XCTest
@testable import MackeysCore

@MainActor
final class HotkeyRegistryTests: XCTestCase {
    func testRegistrationDiffCalculatesAddedRemovedAndUnchanged() {
        let current: Set<KeyChord> = [key("option+l"), key("cmd+r")]
        let next: Set<KeyChord> = [key("cmd+r"), key("ctrl+space")]

        let diff = HotkeyRegistrationDiff.calculate(current: current, next: next)

        XCTAssertEqual(diff.toRegister, [key("ctrl+space")])
        XCTAssertEqual(diff.toUnregister, [key("option+l")])
        XCTAssertEqual(diff.unchanged, [key("cmd+r")])
    }

    func testRefreshRegistersAddedKeyChordsOnlyOnce() {
        let backend = FakeHotkeyBackend()
        let registry = HotkeyRegistry(backend: backend)

        registry.refreshRegistrations(nextKeyChords: [key("option+l"), key("option+l")])

        XCTAssertEqual(backend.registered, [key("option+l")])
        XCTAssertEqual(registry.registeredKeyChords, [key("option+l")])
    }

    func testRefreshUnregistersRemovedKeyChords() {
        let backend = FakeHotkeyBackend()
        let registry = HotkeyRegistry(backend: backend)
        registry.refreshRegistrations(nextKeyChords: [key("option+l"), key("cmd+r")])

        registry.refreshRegistrations(nextKeyChords: [key("cmd+r")])

        XCTAssertEqual(backend.unregistered, [key("option+l")])
        XCTAssertEqual(registry.registeredKeyChords, [key("cmd+r")])
    }

    func testRefreshDoesNotReregisterUnchangedKeyChords() {
        let backend = FakeHotkeyBackend()
        let registry = HotkeyRegistry(backend: backend)
        registry.refreshRegistrations(nextKeyChords: [key("option+l")])

        registry.refreshRegistrations(nextKeyChords: [key("option+l")])

        XCTAssertEqual(backend.registered, [key("option+l")])
    }

    func testRegistrationFailureIsReportedWithoutCrashing() {
        let backend = FakeHotkeyBackend()
        backend.registrationFailureFor = key("option+l")
        let registry = HotkeyRegistry(backend: backend)

        registry.refreshRegistrations(nextKeyChords: [key("option+l")])

        XCTAssertEqual(registry.registeredKeyChords, [])
        XCTAssertEqual(registry.registrationFailures.map(\.keyChord), [key("option+l")])
    }

    func testBackendHotkeyPressDispatchesToRegistryHandler() {
        let backend = FakeHotkeyBackend()
        let registry = HotkeyRegistry(backend: backend)
        var pressedKeyChord: KeyChord?
        registry.onHotkeyPressed = { pressedKeyChord = $0 }

        backend.press(key("option+l"))

        XCTAssertEqual(pressedKeyChord, key("option+l"))
    }
}

@MainActor
private final class FakeHotkeyBackend: HotkeyBackend {
    var onHotkeyPressed: ((KeyChord) -> Void)?
    var registered: [KeyChord] = []
    var unregistered: [KeyChord] = []
    var registrationFailureFor: KeyChord?

    func register(_ keyChord: KeyChord, id: UInt32) throws {
        if registrationFailureFor == keyChord {
            throw FakeHotkeyError.registrationFailed
        }

        registered.append(keyChord)
    }

    func unregister(_ keyChord: KeyChord) throws {
        unregistered.append(keyChord)
    }

    func press(_ keyChord: KeyChord) {
        onHotkeyPressed?(keyChord)
    }
}

private enum FakeHotkeyError: LocalizedError {
    case registrationFailed

    var errorDescription: String? {
        "Fake registration failure."
    }
}

private func key(_ string: String) -> KeyChord {
    try! KeyChord(string)
}
