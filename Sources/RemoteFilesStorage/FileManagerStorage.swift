import Foundation

/// A protocol that defines an interface for interacting with the file system,
/// mirroring key functionalities from `FileManager`.
public protocol FileManagerStorage: Sendable {
    /// Creates a file at the specified path with optional contents and attributes.
    ///
    /// - Parameters:
    ///   - path: The full path to the file to create.
    ///   - data: The contents to write into the file. Pass `nil` to create an empty file.
    ///   - attr: A dictionary containing file attributes. Can be `nil`.
    /// - Returns: `true` if the file was created successfully, otherwise `false`.
    @discardableResult
    func createFile(
        atPath path: String,
        contents data: Data?,
        attributes attr: [FileAttributeKey: Any]?
    ) -> Bool

    /// Returns an array of file and directory names (strings) contained in the specified directory path.
    ///
    /// - Parameter path: The path to the directory.
    /// - Returns: An array of names of files and directories.
    /// - Throws: An error if the contents cannot be read.
    func contentsOfDirectory(atPath path: String) throws -> [String]

    /// Returns an array of file URLs for the contents of the directory at the specified URL.
    ///
    /// - Parameters:
    ///   - url: The URL of the directory to search.
    ///   - keys: The resource keys to prefetch.
    ///   - mask: Options for directory enumeration.
    /// - Returns: An array of file URLs.
    /// - Throws: An error if enumeration fails.
    func contentsOfDirectory(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL]

    /// Returns the contents of the file at the specified path.
    ///
    /// - Parameter path: The path to the file.
    /// - Returns: The file contents as `Data`, or `nil` if the file could not be read.
    func contents(atPath path: String) -> Data?

    /// Creates a directory at the specified URL.
    ///
    /// - Parameters:
    ///   - url: The URL of the directory to create.
    ///   - createIntermediates: If `true`, creates intermediate directories as required.
    ///   - attributes: A dictionary containing the desired attributes for the directory. Can be `nil`.
    /// - Throws: An error if the directory cannot be created.
    func createDirectory(
        at url: URL,
        withIntermediateDirectories createIntermediates: Bool,
        attributes: [FileAttributeKey: Any]?
    ) throws

    /// Recursively enumerates the contents of the directory at the specified URL.
    ///
    /// - Parameters:
    ///   - url: The URL of the directory to search.
    ///   - keys: The resource keys to prefetch.
    ///   - mask: Options for directory enumeration.
    /// - Returns: An array of file URLs.
    /// - Throws: An error if enumeration fails.
    func contentsOfDirectoryRecursively(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL]
}

/// Provides a default shared instance of `FileManager` conforming to `FileManagerStorage`.
extension FileManagerStorage where Self == FileManager {
    /// A shared instance of the default `FileManager`.
    public static var shared: Self {
        .default
    }
}

extension FileManager {
    /// Recursively enumerates the contents of the directory at the specified URL.
    ///
    /// - Parameters:
    ///   - url: The URL of the directory to search.
    ///   - keys: The resource keys to prefetch.
    ///   - mask: Options for directory enumeration.
    /// - Returns: An array of file URLs.
    /// - Throws: An error if enumeration fails.
    public func contentsOfDirectoryRecursively(
        at url: URL,
        includingPropertiesForKeys keys: [URLResourceKey]?,
        options mask: FileManager.DirectoryEnumerationOptions
    ) throws -> [URL] {
        if isDirectory(at: url) {
            var urls: [URL] = []
            let _urls = try contentsOfDirectory(
                at: url, includingPropertiesForKeys: keys, options: mask
            )
            for _url in _urls {
                try urls.append(
                    contentsOf: contentsOfDirectoryRecursively(
                        at: _url,
                        includingPropertiesForKeys: keys,
                        options: mask
                    )
                )
            }
            return urls
        } else {
            return [url]
        }
    }
}

extension FileManager {
    /// Check if file url is directory or not
    /// - Parameter url: The file url.
    /// - Returns: True if folder otherwise is file
    private func isDirectory(at url: URL) -> Bool {
        existence(at: url) == .directory
    }
}

private enum FileExistence: Equatable {
    case none
    case file
    case directory
}

extension FileManager {
    private func existence(at url: URL) -> FileExistence {
        var isDirectory: ObjCBool = false
        let exists = fileExists(atPath: url.path, isDirectory: &isDirectory)

        switch (exists, isDirectory.boolValue) {
        case (false, _): return .none
        case (true, false): return .file
        case (true, true): return .directory
        }
    }
}

extension FileManager: @retroactive @unchecked Sendable {}
extension FileManager: FileManagerStorage {}
