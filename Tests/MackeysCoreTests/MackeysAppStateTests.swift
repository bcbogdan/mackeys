import XCTest
@testable import MackeysCore

@MainActor
final class MackeysAppStateTests: XCTestCase {
    func testInitialStateHasNoShortcuts() {
        let state = MackeysAppState()

        XCTAssertFalse(state.hasShortcuts)
        XCTAssertEqual(state.shortcuts, [])
        XCTAssertNil(state.statusMessage)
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
}
