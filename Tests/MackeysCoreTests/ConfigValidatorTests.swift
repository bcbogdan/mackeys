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
            keys: KeyChord("option+l"),
            scope: .global(exceptApps: []),
            action: .openApp(bundleId: "com.linear")
        )
        let config = MackeysConfig(version: 1, shortcuts: [shortcut, shortcut])

        XCTAssertThrowsError(try validator.validate(config)) { error in
            XCTAssertEqual(error as? ConfigError, .duplicateShortcutID("duplicate"))
        }
    }

    func testEmptyKeybindingFailsValidation() {
        let config = MackeysConfig(
            version: 1,
            shortcuts: [
                ShortcutRule(
                    id: "bad-keys",
                    enabled: true,
                    keys: KeyChord("  "),
                    scope: .global(exceptApps: []),
                    action: .openApp(bundleId: "com.linear")
                )
            ]
        )

        XCTAssertThrowsError(try validator.validate(config)) { error in
            XCTAssertEqual(error as? ConfigError, .invalidKeybinding("bad-keys"))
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
                keys: KeyChord("option+l"),
                scope: .global(exceptApps: ["com.apple.Terminal"]),
                action: .openApp(bundleId: "com.linear")
            )
        ]
    )
}
