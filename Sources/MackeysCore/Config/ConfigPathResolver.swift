import Foundation

public struct ConfigPathResolver {
    private let fileManager: FileManager
    private let homeDirectory: URL

    public init(
        fileManager: FileManager = .default,
        homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
    ) {
        self.fileManager = fileManager
        self.homeDirectory = homeDirectory
    }

    public func resolveConfigURL() throws -> URL {
        let directory = homeDirectory
            .appendingPathComponent(".config", isDirectory: true)
            .appendingPathComponent("mackeys", isDirectory: true)

        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent("config.json", isDirectory: false)
    }
}
