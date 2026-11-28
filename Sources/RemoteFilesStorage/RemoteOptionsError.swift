import Foundation

/// A unified error type for all remote storage operations.
///
/// Covers both storage-level errors (not found, invalid path, empty data)
/// and configuration errors (missing required options).
public struct RemoteStorageError: Error, Sendable, Hashable {
    /// The category of the error.
    public let kind: Kind

    /// A human-readable description of what went wrong.
    public let detail: String

    /// An optional actionable hint for the caller to resolve the issue.
    public let solution: String?

    /// The possible error categories.
    public enum Kind: Sendable, Hashable {
        /// The specified remote file was not found.
        case notFound

        /// The provided file path is invalid or malformed.
        case invalidPath

        /// The file exists but contains no data.
        case emptyData

        /// A required configuration option is missing.
        case missingOption
    }

    /// Creates a new `RemoteStorageError`.
    ///
    /// - Parameters:
    ///   - kind: The error category.
    ///   - detail: A description of the error.
    ///   - solution: An optional hint on how to fix the issue.
    init(kind: Kind, detail: String, solution: String? = nil) {
        self.kind = kind
        self.detail = detail
        self.solution = solution
    }

    // MARK: - Factory methods

    /// The specified key was not found in remote storage.
    ///
    /// - Parameter key: The key that was not found.
    /// - Returns: A configured `RemoteStorageError`.
    public static func notFound(_ key: String) -> Self {
        .init(
            kind: .notFound,
            detail: "Key '\(key)' not found in remote storage.",
            solution: "Verify the key exists with `ls()` before calling `get()`."
        )
    }

    /// The provided file path is invalid or could not be resolved.
    ///
    /// - Parameter path: The invalid path.
    /// - Returns: A configured `RemoteStorageError`.
    public static func invalidPath(_ path: String) -> Self {
        .init(
            kind: .invalidPath,
            detail: "Invalid path: '\(path)'.",
            solution: "Ensure the path is a valid absolute or relative file system path."
        )
    }

    /// The file at the given path is empty or could not be read.
    ///
    /// - Parameter path: The path to the unreadable file.
    /// - Returns: A configured `RemoteStorageError`.
    public static func emptyData(_ path: String) -> Self {
        .init(
            kind: .emptyData,
            detail: "No data found at '\(path)'.",
            solution: "Check that the file exists, is not empty, and is readable."
        )
    }

    /// A required configuration option is missing.
    ///
    /// - Parameters:
    ///   - name: The name of the missing option.
    ///   - message: A description of the issue.
    ///   - solution: An actionable hint showing how to provide the missing value.
    /// - Returns: A configured `RemoteStorageError`.
    public static func missingOption(name: String, message: String, solution: String) -> Self {
        .init(
            kind: .missingOption,
            detail: message,
            solution: solution
        )
    }
}
