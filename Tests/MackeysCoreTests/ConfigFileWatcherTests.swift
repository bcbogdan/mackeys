import XCTest
@testable import MackeysCore

final class ConfigFileWatcherTests: XCTestCase {
    func testDebouncesMultipleChangesIntoOneCallback() {
        let expectation = expectation(description: "debounced callback")
        expectation.expectedFulfillmentCount = 1
        expectation.assertForOverFulfill = true
        let watcher = ConfigFileWatcher(configURL: temporaryConfigURL(), debounceInterval: 0.05)

        watcher.start {
            expectation.fulfill()
        }

        watcher.notifyChangedForTesting()
        watcher.notifyChangedForTesting()
        watcher.notifyChangedForTesting()

        wait(for: [expectation], timeout: 0.5)
        watcher.stop()
    }

    func testStopCancelsPendingCallback() {
        let expectation = expectation(description: "callback should not fire")
        expectation.isInverted = true
        let watcher = ConfigFileWatcher(configURL: temporaryConfigURL(), debounceInterval: 0.05)

        watcher.start {
            expectation.fulfill()
        }
        watcher.notifyChangedForTesting()
        watcher.stop()

        wait(for: [expectation], timeout: 0.2)
    }

    func testDirectoryWriteTriggersCallback() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let configURL = directory.appendingPathComponent("config.json")
        try "{}".write(to: configURL, atomically: true, encoding: .utf8)
        let expectation = expectation(description: "file watcher callback")
        let watcher = ConfigFileWatcher(configURL: configURL, debounceInterval: 0.05)

        watcher.start {
            expectation.fulfill()
        }
        try "{\"version\":1,\"shortcuts\":[]}".write(to: configURL, atomically: true, encoding: .utf8)

        wait(for: [expectation], timeout: 2.0)
        watcher.stop()
    }

    private func temporaryConfigURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
            .appendingPathComponent("config.json")
    }
}
