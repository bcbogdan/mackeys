import XCTest
@testable import MackeysCore

@MainActor
final class ActionRunnerTests: XCTestCase {
    func testRoutesOpenAppActionToAppOpener() throws {
        let opener = FakeActionAppOpener()
        let runner = ActionRunner(appOpener: opener)

        try runner.run(.openApp(bundleId: "com.apple.Safari"))

        XCTAssertEqual(opener.openedBundleIDs, ["com.apple.Safari"])
    }

    func testOpenAppFailurePropagates() {
        let opener = FakeActionAppOpener()
        opener.failure = ActionRunnerError.appNotFound("com.missing.App")
        let runner = ActionRunner(appOpener: opener)

        XCTAssertThrowsError(try runner.run(.openApp(bundleId: "com.missing.App"))) { error in
            XCTAssertEqual(error as? ActionRunnerError, .appNotFound("com.missing.App"))
        }
    }

    func testWindowActionsAreNotImplementedYet() {
        let runner = ActionRunner(appOpener: FakeActionAppOpener())

        XCTAssertThrowsError(try runner.run(.window(.maximize))) { error in
            XCTAssertEqual(
                error as? ActionRunnerError,
                .unsupportedAction("Window action \"maximize\" is not implemented yet.")
            )
        }
    }

    func testValidOpenAppActionDecodes() throws {
        let data = Data(#"{"type":"openApp","bundleId":"com.apple.Safari"}"#.utf8)

        let action = try JSONDecoder().decode(ShortcutAction.self, from: data)

        XCTAssertEqual(action, .openApp(bundleId: "com.apple.Safari"))
    }

    func testInvalidOpenAppActionFailsDecoding() {
        let data = Data(#"{"type":"openApp"}"#.utf8)

        XCTAssertThrowsError(try JSONDecoder().decode(ShortcutAction.self, from: data))
    }
}

@MainActor
private final class FakeActionAppOpener: AppOpening {
    var openedBundleIDs: [String] = []
    var failure: Error?

    func openApplication(bundleID: String) throws {
        if let failure {
            throw failure
        }

        openedBundleIDs.append(bundleID)
    }
}
