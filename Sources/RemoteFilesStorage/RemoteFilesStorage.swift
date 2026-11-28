import Foundation
#if os(Linux)
import Glibc
#endif

/// Represents access control levels for files or resources.
///
/// Used to define permissions for owners or the public, typically in remote file storage systems (e.g., S3).
public enum ACL: Sendable {
    /// Grants read-only access to the owner.
    case ownerRead

    /// Grants full control (read and write) to the owner.
    case ownerFullControl

    /// Grants read-only access to the public.
    case publicRead

    /// Grants read and write access to the public.
    case publicReadWrite
}

/// A protocol defining the interface for remote file storage systems (e.g., AWS S3, GCS).
///
/// Provides both synchronous and asynchronous methods for basic file operations such as
/// retrieving, uploading, listing, and deleting remote files.
public protocol RemoteFilesStorage: Sendable {
    // MARK: - Get

    /// Retrieves the data for the file identified by the given key.
    ///
    /// - Parameter key: The unique key or path to the file in the remote storage.
    /// - Returns: The file's contents as `Data`.
    func get(key: String) throws -> Data

    /// Asynchronously retrieves the data for the file identified by the given key.
    ///
    /// - Parameter key: The unique key or path to the file in the remote storage.
    /// - Returns: The file's contents as `Data`.
    func get(key: String) async throws -> Data

    /// Downloads the file and stores it locally at the given path.
    ///
    /// - Parameters:
    ///   - key: The remote key identifying the file.
    ///   - into: The local path where the file should be saved.
    func get(key: String, into: String) throws

    /// Asynchronously downloads the file and stores it locally at the given path.
    ///
    /// - Parameters:
    ///   - key: The remote key identifying the file.
    ///   - into: The local path where the file should be saved.
    func get(key: String, into: String) async throws

    // MARK: - List

    /// Lists the keys of files stored under a given prefix or path.
    ///
    /// - Parameter key: Optional key prefix to filter the listing.
    /// - Returns: An array of string keys representing stored files.
    func ls(key: String?) throws -> [String]

    /// Asynchronously lists the keys of files stored under a given prefix or path.
    ///
    /// - Parameter key: Optional key prefix to filter the listing.
    /// - Returns: An array of string keys representing stored files.
    func ls(key: String?) async throws -> [String]

    // MARK: - Put

    /// Asynchronously uploads data to the given remote key using the specified access control.
    ///
    /// - Parameters:
    ///   - key: The remote key to write to.
    ///   - data: The data to be uploaded.
    ///   - acl: The access control level for the uploaded file. Pass `nil` to omit the ACL header.
    func put(key: String, data: Data, acl: ACL?) async throws

    /// Uploads data to the given remote key using the specified access control.
    ///
    /// - Parameters:
    ///   - key: The remote key to write to.
    ///   - data: The data to be uploaded.
    ///   - acl: The access control level for the uploaded file. Pass `nil` to omit the ACL header.
    func put(key: String, data: Data, acl: ACL?) throws

    /// Uploads a local file at a given path into a specified remote location with the provided ACL.
    ///
    /// - Parameters:
    ///   - path: The local file path.
    ///   - into: The destination key or directory in remote storage.
    ///   - acl: The access control level. Pass `nil` to omit the ACL header.
    func put(path: String, into: String, acl: ACL?) throws

    /// Asynchronously uploads a local file at a given path into a specified remote location with the provided
    /// ACL.
    ///
    /// - Parameters:
    ///   - path: The local file path.
    ///   - into: The destination key or directory in remote storage.
    ///   - acl: The access control level. Pass `nil` to omit the ACL header.
    func put(path: String, into: String, acl: ACL?) async throws

    // MARK: - Delete

    /// Deletes a file from remote storage using the specified key.
    ///
    /// - Parameter key: The remote key identifying the file to be deleted.
    func delete(key: String) throws

    /// Asynchronously deletes a file from remote storage using the specified key.
    ///
    /// - Parameter key: The remote key identifying the file to be deleted.
    func delete(key: String) async throws

    // MARK: - Shutdown

    /// Gracefully shuts down the underlying client connection.
    ///
    /// Callers should invoke this before releasing their reference to avoid
    /// blocking the thread during `deinit`.
    func shutdown() async throws
}

extension RemoteFilesStorage {
    /// Synchronously lists file keys in remote storage, with an optional prefix key.
    ///
    /// - Parameter key: An optional prefix or directory path to filter the file listing.
    /// - Returns: An array of file keys as `String`.
    /// - Throws: An error if the listing operation fails.
    public func ls(key: String? = nil) throws -> [String] {
        try ls(key: key)
    }

    /// Asynchronously lists file keys in remote storage, with an optional prefix key.
    ///
    /// - Parameter key: An optional prefix or directory path to filter the file listing.
    /// - Returns: An array of file keys as `String`.
    /// - Throws: An error if the listing operation fails.
    public func ls(key: String? = nil) async throws -> [String] {
        try await ls(key: key)
    }

    /// Uploads data to the given remote key, optionally setting an access control level.
    ///
    /// - Parameters:
    ///   - key: The remote key to write to.
    ///   - data: The data to be uploaded.
    ///   - acl: The access control level. Defaults to `nil` (bucket default applies).
    /// - Throws: An error if the upload fails.
    public func put(key: String, data: Data, acl: ACL? = nil) throws {
        try put(key: key, data: data, acl: acl)
    }

    /// Asynchronously uploads data to the given remote key, optionally setting an access control level.
    ///
    /// - Parameters:
    ///   - key: The remote key to write to.
    ///   - data: The data to be uploaded.
    ///   - acl: The access control level. Defaults to `nil` (bucket default applies).
    /// - Throws: An error if the upload fails.
    public func put(key: String, data: Data, acl: ACL? = nil) async throws {
        try await put(key: key, data: data, acl: acl)
    }

    /// Uploads a local file or directory into remote storage, optionally setting an access control level.
    ///
    /// - Parameters:
    ///   - path: The local file or directory path.
    ///   - into: The destination key or directory in remote storage.
    ///   - acl: The access control level. Defaults to `nil` (bucket default applies).
    /// - Throws: An error if the upload fails.
    public func put(path: String, into: String, acl: ACL? = nil) throws {
        try put(path: path, into: into, acl: acl)
    }

    /// Asynchronously uploads a local file or directory into remote storage, optionally setting an access
    /// control level.
    ///
    /// - Parameters:
    ///   - path: The local file or directory path.
    ///   - into: The destination key or directory in remote storage.
    ///   - acl: The access control level. Defaults to `nil` (bucket default applies).
    /// - Throws: An error if the upload fails.
    public func put(path: String, into: String, acl: ACL? = nil) async throws {
        try await put(path: path, into: into, acl: acl)
    }
}
