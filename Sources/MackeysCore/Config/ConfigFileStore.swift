import Foundation

public struct ConfigFileStore {
    public let configURL: URL
    private let fileManager: FileManager
    private let validator: ConfigValidator
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(
        configURL: URL,
        fileManager: FileManager = .default,
        validator: ConfigValidator = ConfigValidator()
    ) {
        self.configURL = configURL
        self.fileManager = fileManager
        self.validator = validator

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        self.encoder = encoder
        self.decoder = JSONDecoder()
    }

    public init(
        pathResolver: ConfigPathResolver = ConfigPathResolver(),
        fileManager: FileManager = .default,
        validator: ConfigValidator = ConfigValidator()
    ) throws {
        try self.init(
            configURL: pathResolver.resolveConfigURL(),
            fileManager: fileManager,
            validator: validator
        )
    }

    public func load() throws -> MackeysConfig {
        try createDefaultConfigIfMissing()

        let data = try Data(contentsOf: configURL)
        let config: MackeysConfig

        do {
            config = try decoder.decode(MackeysConfig.self, from: data)
        } catch let configError as ConfigError {
            throw configError
        } catch {
            throw ConfigError.invalidJSON(error.localizedDescription)
        }

        try validator.validate(config)
        return config
    }

    public func save(_ config: MackeysConfig) throws {
        try validator.validate(config)
        let data = try encoder.encode(config)
        try data.write(to: configURL, options: .atomic)
    }

    public func createDefaultConfigIfMissing() throws {
        guard !fileManager.fileExists(atPath: configURL.path) else {
            return
        }

        try fileManager.createDirectory(
            at: configURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let data = try encoder.encode(MackeysConfig.defaultConfig)
        try data.write(to: configURL, options: .atomic)
    }
}
