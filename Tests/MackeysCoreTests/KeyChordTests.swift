import XCTest
@testable import MackeysCore

final class KeyChordTests: XCTestCase {
    func testCommonShortcutsParse() throws {
        XCTAssertEqual(try KeyChord("option+l").rawValue, "option+l")
        XCTAssertEqual(try KeyChord("cmd+r").rawValue, "cmd+r")
        XCTAssertEqual(try KeyChord("cmd+shift+p").rawValue, "cmd+shift+p")
        XCTAssertEqual(try KeyChord("ctrl+space").rawValue, "ctrl+space")
    }

    func testModifierAliasesNormalize() throws {
        XCTAssertEqual(try KeyChord("command+p").rawValue, "cmd+p")
        XCTAssertEqual(try KeyChord("alt+l").rawValue, "option+l")
        XCTAssertEqual(try KeyChord("control+c").rawValue, "ctrl+c")
    }

    func testSpecialKeysParse() throws {
        for key in ["left", "right", "up", "down", "space", "return", "escape", "tab"] {
            XCTAssertEqual(try KeyChord("ctrl+\(key)").rawValue, "ctrl+\(key)")
        }
    }

    func testFunctionKeysParse() throws {
        for number in 1...12 {
            XCTAssertEqual(try KeyChord("cmd+f\(number)").rawValue, "cmd+f\(number)")
        }
    }

    func testInputIsCaseAndWhitespaceInsensitive() throws {
        XCTAssertEqual(try KeyChord(" Command + Shift + P ").rawValue, "cmd+shift+p")
    }

    func testModifierOrderNormalizes() throws {
        XCTAssertEqual(try KeyChord("shift+cmd+p").rawValue, "cmd+shift+p")
        XCTAssertEqual(try KeyChord("ctrl+option+cmd+shift+p").rawValue, "cmd+option+ctrl+shift+p")
    }

    func testInvalidStringsFailClearly() {
        assertParseError("", .empty)
        assertParseError("cmd+", .missingBaseKey)
        assertParseError("cmd+shift", .missingBaseKey)
        assertParseError("cmd+p+l", .repeatedKey)
        assertParseError("cmd+cmd+p", .duplicateModifier("cmd"))
        assertParseError("hyper+p", .unknownModifier("hyper"))
        assertParseError("cmd+delete", .unsupportedKey("delete"))
        assertParseError("cmd+f13", .unsupportedKey("f13"))
    }

    private func assertParseError(_ string: String, _ expectedError: KeyChordParseError) {
        XCTAssertThrowsError(try KeyChord(string)) { error in
            XCTAssertEqual(error as? KeyChordParseError, expectedError)
        }
    }
}
