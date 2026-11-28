import Foundation
import NIOCore
@preconcurrency import Path
import SotoS3
#if os(Linux)
import Glibc
#endif
import RemoteFilesStorage

extension ACL {
    fileprivate func s3ACL() -> S3.ObjectCannedACL {
        switch self {
        case .ownerRead:
            S3.ObjectCannedACL.bucketOwnerRead
        case .ownerFullControl:
            S3.ObjectCannedACL.bucketOwnerFullControl
        case .publicRead:
            S3.ObjectCannedACL.publicRead
        case .publicReadWrite:
            S3.ObjectCannedACL.publicReadWrite
        }
    }
}

final class RemoteFilesStorageAWSS3: RemoteFilesStorage, Sendable {
    private let s3: any S3Service
    private let bucket: String
    private let fileManager: FileManagerStorage

    init(
        host: URL,
        accessKeyID: String,
        secretKey: String,
        bucket: String,
        fileManager: FileManagerStorage = .shared,
        options: RemoteFilesOptions,
        middleware: (any AWSMiddlewareProtocol)? = nil
    ) {
        self.bucket = bucket
        self.fileManager = fileManager

        let client = if let middleware {
            AWSClient(
                credentialProvider: .static(
                    accessKeyId: accessKeyID,
                    secretAccessKey: secretKey,
                    sessionToken: nil
                ),
                middleware: middleware
            )
        } else {
            AWSClient(
                credentialProvider: .static(
                    accessKeyId: accessKeyID,
                    secretAccessKey: secretKey,
                    sessionToken: nil
                )
            )
        }

        self.s3 = S3(
            client: client,
            region: options.awsRegion,
            endpoint: host.absoluteString,
            timeout: .seconds(options.timeout.seconds),
            byteBufferAllocator: ByteBufferAllocator()
        )
    }

    /// Test-only initializer that accepts a mock S3 client.
    init(
        s3: any S3Service,
        bucket: String,
        fileManager: FileManagerStorage = .shared
    ) {
        self.s3 = s3
        self.bucket = bucket
        self.fileManager = fileManager
    }

    func shutdown() async throws {
        try await s3.shutdownClient()
    }

    deinit {
        // Safety net — callers should prefer calling shutdown() before releasing
        try? self.s3.syncShutdownClient()
    }

    // MARK: - Get

    func get(
        key: String
    ) throws -> Data {
        try runBlocking { try await self.get(key: key) }
    }

    func get(
        key: String
    ) async throws -> Data {
        let request = S3.GetObjectRequest(bucket: bucket, key: key)
        let output = try await s3.getObject(request)
        let buffer = try await output.body.collect(upTo: .max)
        guard let data = buffer.getData(at: 0, length: buffer.readableBytes) else {
            throw RemoteStorageError.notFound(key)
        }

        return data
    }

    func get(
        key: String,
        into: String
    ) throws {
        try runBlocking { try await self.get(key: key, into: into) }
    }

    func get(
        key: String,
        into: String
    ) async throws {
        let destination = try AbsolutePath(validating: into, relativeTo: .currentWorkingDirectory)
        if destination.basenameWithoutExt.isEmpty {
            let data = try await get(key: key)
            try fileManager.createDirectory(
                at: destination.parentDirectory.path,
                withIntermediateDirectories: true,
                attributes: nil
            )
            fileManager.createFile(atPath: destination.pathString, contents: data, attributes: nil)
        } else {
            let files = try await ls(key: key)
            try await withThrowingTaskGroup(of: Void.self) { group in
                for file in files {
                    group.addTask {
                        let data: Data = try await self.get(key: file)
                        let relativeKey = try RelativePath(validating: file)
                        let key = relativeKey.pathString.hasPrefix(into) ? relativeKey
                            .pathString : "\(into)/\(relativeKey.pathString)"
                        let destination = try AbsolutePath(
                            validating: key,
                            relativeTo: .currentWorkingDirectory
                        )
                        try self.fileManager.createDirectory(
                            at: destination.parentDirectory.path,
                            withIntermediateDirectories: true,
                            attributes: nil
                        )
                        self.fileManager.createFile(
                            atPath: destination.pathString,
                            contents: data,
                            attributes: nil
                        )
                    }
                }
                try await group.waitForAll()
            }
        }
    }

    // MARK: - List

    func ls(
        key: String? = nil
    ) throws -> [String] {
        try runBlocking { try await self.ls(key: key) }
    }

    func ls(
        key: String? = nil
    ) async throws -> [String] {
        var continuationToken: String?
        var shouldContinue = true

        var keys = [String]()

        while shouldContinue {
            let listRequest = S3.ListObjectsV2Request(
                bucket: bucket,
                continuationToken: continuationToken,
                prefix: key
            )
            let output = try await s3.listObjectsV2(listRequest)
            if let content = output.contents {
                keys.append(contentsOf: content.compactMap { $0.key })
            }
            shouldContinue = output.isTruncated ?? false
            continuationToken = output.continuationToken
        }

        return keys
    }

    // MARK: - Put

    func put(
        key: String,
        data: Data,
        acl: ACL? = nil
    ) throws {
        try runBlocking { try await self.put(key: key, data: data, acl: acl) }
    }

    func put(
        key: String,
        data: Data,
        acl: ACL? = nil
    ) async throws {
        let request = S3.PutObjectRequest(
            acl: acl?.s3ACL(),
            body: .init(bytes: data),
            bucket: bucket,
            contentLength: Int64(data.count),
            key: key
        )
        _ = try await s3.putObject(request)
    }

    func put(
        path: String,
        into: String,
        acl: ACL? = nil
    ) throws {
        try runBlocking { try await self.put(path: path, into: into, acl: acl) }
    }

    func put(
        path: String,
        into: String,
        acl: ACL? = nil
    ) async throws {
        let originPath = try AbsolutePath(validating: path, relativeTo: .currentWorkingDirectory)
        if originPath.isFile {
            guard let data = fileManager.contents(atPath: originPath.pathString) else {
                throw RemoteStorageError.emptyData(originPath.pathString)
            }

            try await put(key: into, data: data, acl: acl)
        } else {
            let files = try fileManager.contentsOfDirectoryRecursively(
                at: originPath.path,
                includingPropertiesForKeys: nil,
                options: .skipsHiddenFiles
            ).compactMap { $0.path().removingPercentEncoding }.map { try AbsolutePath(validating: $0) }
            try await withThrowingTaskGroup(of: Void.self) { group in
                for file in files {
                    guard let data = fileManager.contents(atPath: file.pathString) else {
                        throw RemoteStorageError.emptyData(file.pathString)
                    }

                    let relativeKey = file.relative(to: .currentWorkingDirectory)
                    let key = relativeKey.pathString.hasPrefix(into) ? relativeKey
                        .pathString : "\(into)/\(relativeKey.pathString)"
                    group.addTask {
                        try await self.put(
                            key: key,
                            data: data,
                            acl: acl
                        )
                    }
                }

                try await group.waitForAll()
            }
        }
    }

    // MARK: - Delete

    func delete(key: String) throws {
        try runBlocking { try await self.delete(key: key) }
    }

    func delete(key: String) async throws {
        let request = S3.DeleteObjectRequest(
            bucket: bucket,
            key: key
        )
        _ = try await s3.deleteObject(request)
    }
}

// MARK: - Sync-over-async bridge

/// Runs an async closure synchronously by blocking the current thread.
/// Used to preserve the sync protocol variants required by `RemoteFilesStorage`.
@discardableResult
private func runBlocking<T: Sendable>(_ work: @escaping @Sendable () async throws -> T) throws -> T {
    let semaphore = DispatchSemaphore(value: 0)
    nonisolated(unsafe) var result: Result<T, any Error>?
    Task {
        do {
            let value = try await work()
            result = .success(value)
        } catch {
            result = .failure(error)
        }
        semaphore.signal()
    }
    semaphore.wait()
    return try result!.get() // safe: always set before signal
}
