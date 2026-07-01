import XCTest
@testable import MackeysCore

final class ConfigValidatorTests: XCTestCase {
    private let validator = ConfigValidator()

    func testValidConfigPassesValidation() throws {
        try validator.validate(.sample)
    }

    func testUnsupportedVersionFailsValidation() {
        let config = MackeysConfig(version: 2, shortcuts: [])

        XCTAssertThrowsError(try validator.validate(config)) { error in
            XCTAssertEqual(error as? ConfigError, .unsupportedVersion(2))
        }
    }

    func testDuplicateShortcutIDsFailValidation() {
        let shortcut = ShortcutRule(
            id: "duplicate",
            enabled: true,
            keys: KeyChord(key: .character("l"), modifiers: [.option]),
            scope: .global(exceptApps: []),
            action: .openApp(bundleId: "com.linear")
        )
        let config = MackeysConfig(version: 1, shortcuts: [shortcut, shortcut])

        XCTAssertThrowsError(try validator.validate(config)) { error in
            XCTAssertEqual(error as? ConfigError, .duplicateShortcutID("duplicate"))
        }
    }

    func testEmptyAppScopeFailsValidation() {
        let config = MackeysConfig(
            version: 1,
            shortcuts: [
                ShortcutRule(
                    id: "empty-app-scope",
                    enabled: true,
                    keys: KeyChord(key: .character("l"), modifiers: [.option]),
                    scope: .app(apps: []),
                    action: .openApp(bundleId: "com.linear")
                )
            ]
        )

        XCTAssertThrowsError(try validator.validate(config)) { error in
            XCTAssertEqual(error as? ConfigError, .emptyAppScope("empty-app-scope"))
        }
    }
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
}
