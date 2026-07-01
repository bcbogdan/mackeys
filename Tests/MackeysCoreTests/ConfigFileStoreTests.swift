import XCTest
@testable import MackeysCore

final class ConfigFileStoreTests: XCTestCase {
    func testLoadCreatesDefaultConfigWhenMissing() throws {
        let configURL = try makeTemporaryDirectory().appendingPathComponent("config.json")
        let store = ConfigFileStore(configURL: configURL)

        let config = try store.load()

        XCTAssertEqual(config, .defaultConfig)
        XCTAssertTrue(FileManager.default.fileExists(atPath: configURL.path))
    }

    func testStoreReadsAndWritesThroughSymlinkedDirectory() throws {
        let targetDirectory = try makeTemporaryDirectory()
        let linkDirectory = try makeTemporaryDirectory().appendingPathComponent("mackeys")
        try FileManager.default.createSymbolicLink(at: linkDirectory, withDestinationURL: targetDirectory)
        let store = ConfigFileStore(configURL: linkDirectory.appendingPathComponent("config.json"))

        try store.save(.sample)
        let loadedConfig = try store.load()

        XCTAssertEqual(loadedConfig, .sample)
        XCTAssertTrue(FileManager.default.fileExists(atPath: targetDirectory.appendingPathComponent("config.json").path))
    }

    func testLoadMalformedJSONThrowsConfigError() throws {
        let configURL = try makeTemporaryDirectory().appendingPathComponent("config.json")
        try "{".write(to: configURL, atomically: true, encoding: .utf8)
        let store = ConfigFileStore(configURL: configURL)

        XCTAssertThrowsError(try store.load()) { error in
            guard case ConfigError.invalidJSON = error else {
                return XCTFail("Expected invalidJSON, got \(error)")
            }
        }
    }

    func testLoadInvalidKeybindingThrowsConfigError() throws {
        let configURL = try makeTemporaryDirectory().appendingPathComponent("config.json")
        try Self.invalidKeybindingJSON.write(to: configURL, atomically: true, encoding: .utf8)
        let store = ConfigFileStore(configURL: configURL)

        XCTAssertThrowsError(try store.load()) { error in
            XCTAssertEqual(error as? ConfigError, .invalidKeybinding("bad-keys"))
        }
    }

    func testSaveWritesStablePrettyPrintedJSON() throws {
        let configURL = try makeTemporaryDirectory().appendingPathComponent("config.json")
        let store = ConfigFileStore(configURL: configURL)

        try store.save(.sample)

        let savedJSON = try String(contentsOf: configURL, encoding: .utf8)
        XCTAssertEqual(savedJSON, Self.sampleJSON)
    }

    private static let sampleJSON = """
    {
      "shortcuts" : [
        {
          "action" : {
            "bundleId" : "com.linear",
            "type" : "openApp"
          },
          "enabled" : true,
          "id" : "open-linear",
          "keys" : "option+l",
          "scope" : {
            "exceptApps" : [
              "com.apple.Terminal"
            ],
            "type" : "global"
          }
        }
      ],
      "version" : 1
    }
    """
}

private func makeTemporaryDirectory() throws -> URL {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory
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

private extension ConfigFileStoreTests {
    static let invalidKeybindingJSON = """
    {
      "version": 1,
      "shortcuts": [
        {
          "id": "bad-keys",
          "enabled": true,
          "keys": "cmd+",
          "scope": {
            "type": "global",
            "exceptApps": []
          },
          "action": {
            "type": "openApp",
            "bundleId": "com.linear"
          }
        }
      ]
    }
    """
}
