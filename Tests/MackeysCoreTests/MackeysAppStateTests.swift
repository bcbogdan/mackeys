import XCTest
@testable import MackeysCore

@MainActor
final class MackeysAppStateTests: XCTestCase {
    func testInitialStateHasNoShortcuts() {
        let state = MackeysAppState()

        XCTAssertFalse(state.hasShortcuts)
        XCTAssertEqual(state.shortcuts, [])
        XCTAssertNil(state.statusMessage)
        XCTAssertNil(state.configErrorMessage)
        XCTAssertNil(state.activeBundleID)
    }

    func testBeginAddingShortcutShowsPlaceholderStatus() {
        let state = MackeysAppState()

        state.beginAddingShortcut()

        XCTAssertEqual(state.statusMessage, "Shortcut editing will be added in a later phase.")
    }

    func testClearStatusMessage() {
        let state = MackeysAppState()
        state.beginAddingShortcut()

        state.clearStatusMessage()

        XCTAssertNil(state.statusMessage)
    }

    func testReloadValidConfigUpdatesShortcutSummaries() throws {
        let configURL = try makeTemporaryConfigURL()
        let store = ConfigFileStore(configURL: configURL)
        try store.save(.sample)

        let state = MackeysAppState(configStore: store)

        XCTAssertEqual(state.shortcuts.count, 1)
        XCTAssertEqual(state.shortcuts.first?.id, "open-linear")
        XCTAssertEqual(state.shortcuts.first?.keys, "option+l")
        XCTAssertNil(state.configErrorMessage)
    }

    func testReloadInvalidConfigKeepsLastValidShortcuts() throws {
        let configURL = try makeTemporaryConfigURL()
        let store = ConfigFileStore(configURL: configURL)
        try store.save(.sample)
        let state = MackeysAppState(configStore: store)
        try "not json".write(to: configURL, atomically: true, encoding: .utf8)

        state.reloadConfig()

        XCTAssertEqual(state.shortcuts.count, 1)
        XCTAssertEqual(state.shortcuts.first?.id, "open-linear")
        XCTAssertNotNil(state.configErrorMessage)
    }

    func testActiveApplicationBundleIDCanBeInjected() {
        let state = MackeysAppState()

        state.activeApplicationDidChange(to: "com.apple.finder")

        XCTAssertEqual(state.activeBundleID, "com.apple.finder")
    }

    func testActiveApplicationBundleIDCanChangeRapidly() {
        let state = MackeysAppState()

        state.activeApplicationDidChange(to: "com.apple.finder")
        state.activeApplicationDidChange(to: "com.apple.Terminal")
        state.activeApplicationDidChange(to: "com.apple.Safari")

        XCTAssertEqual(state.activeBundleID, "com.apple.Safari")
    }

    func testNilActiveApplicationBundleIDDoesNotCrashConsumers() {
        let state = MackeysAppState()
        state.activeApplicationDidChange(to: "com.apple.finder")

        state.activeApplicationDidChange(to: nil)

        XCTAssertNil(state.activeBundleID)
    }

    func testActiveAppChangeRefreshesHotkeyRegistrations() throws {
        let configURL = try makeTemporaryConfigURL()
        let store = ConfigFileStore(configURL: configURL)
        try store.save(.terminalSpecific)
        let backend = AppStateFakeHotkeyBackend()
        let registry = HotkeyRegistry(backend: backend)
        let state = MackeysAppState(configStore: store, hotkeyRegistry: registry)

        state.activeApplicationDidChange(to: "com.apple.finder")
        XCTAssertEqual(registry.registeredKeyChords, [])

        state.activeApplicationDidChange(to: "com.apple.Terminal")
        XCTAssertEqual(registry.registeredKeyChords, [try KeyChord("option+l")])
    }

    func testInvalidReloadKeepsExistingHotkeyRegistrations() throws {
        let configURL = try makeTemporaryConfigURL()
        let store = ConfigFileStore(configURL: configURL)
        try store.save(.sample)
        let backend = AppStateFakeHotkeyBackend()
        let registry = HotkeyRegistry(backend: backend)
        let state = MackeysAppState(configStore: store, hotkeyRegistry: registry)
        state.activeApplicationDidChange(to: "com.apple.finder")
        try "not json".write(to: configURL, atomically: true, encoding: .utf8)

        state.reloadConfig()

        XCTAssertEqual(registry.registeredKeyChords, [try KeyChord("option+l")])
    }

    func testHotkeyPressResolvesActiveRule() throws {
        let configURL = try makeTemporaryConfigURL()
        let store = ConfigFileStore(configURL: configURL)
        try store.save(.sample)
        let backend = AppStateFakeHotkeyBackend()
        let registry = HotkeyRegistry(backend: backend)
        let state = MackeysAppState(configStore: store, hotkeyRegistry: registry)
        state.activeApplicationDidChange(to: "com.apple.finder")

        backend.press(try KeyChord("option+l"))

        XCTAssertEqual(state.statusMessage, "Shortcut \"open-linear\" pressed. Actions arrive in Phase 7.")
    }
}

@MainActor
private final class AppStateFakeHotkeyBackend: HotkeyBackend {
    var onHotkeyPressed: ((KeyChord) -> Void)?

    func register(_ keyChord: KeyChord, id: UInt32) throws {}

    func unregister(_ keyChord: KeyChord) throws {}

    func press(_ keyChord: KeyChord) {
        onHotkeyPressed?(keyChord)
    }
}

private func makeTemporaryConfigURL() throws -> URL {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory.appendingPathComponent("config.json")
}

private extension MackeysConfig {
    static let sample = MackeysConfig(
        version: 1,
        shortcuts: [
            ShortcutRule(
                id: "open-linear",
                enabled: true,
                keys: KeyChord(key: .character("l"), modifiers: [.option]),
                scope: .global(exceptApps: ["com.apple.Terminal"]),
                action: .openApp(bundleId: "com.linear")
            )
        ]
    )

    static let terminalSpecific = MackeysConfig(
        version: 1,
        shortcuts: [
            ShortcutRule(
                id: "terminal-only",
                enabled: true,
                keys: KeyChord(key: .character("l"), modifiers: [.option]),
                scope: .app(apps: ["com.apple.Terminal"]),
                action: .openApp(bundleId: "com.linear")
            )
        ]
    )
}
