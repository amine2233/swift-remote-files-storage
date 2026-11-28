import Foundation
import Logging
import NIOCore
import SotoS3
@testable import RemoteFilesStorageAWSS3

final class MockS3Service: S3Service, @unchecked Sendable {
    // MARK: - Recorded calls

    var getObjectCalls: [S3.GetObjectRequest] = []
    var putObjectCalls: [S3.PutObjectRequest] = []
    var listObjectsV2Calls: [S3.ListObjectsV2Request] = []
    var deleteObjectCalls: [S3.DeleteObjectRequest] = []

    // MARK: - Configurable handlers

    var getObjectHandler: ((S3.GetObjectRequest) async throws -> S3.GetObjectOutput)?
    var putObjectHandler: ((S3.PutObjectRequest) async throws -> S3.PutObjectOutput)?
    var listObjectsV2Handler: ((S3.ListObjectsV2Request) async throws -> S3.ListObjectsV2Output)?
    var deleteObjectHandler: ((S3.DeleteObjectRequest) async throws -> S3.DeleteObjectOutput)?

    // MARK: - S3Service

    func getObject(_ input: S3.GetObjectRequest, logger: Logger) async throws -> S3.GetObjectOutput {
        getObjectCalls.append(input)
        guard let handler = getObjectHandler else {
            fatalError("getObjectHandler not configured")
        }

        return try await handler(input)
    }

    func putObject(_ input: S3.PutObjectRequest, logger: Logger) async throws -> S3.PutObjectOutput {
        putObjectCalls.append(input)
        guard let handler = putObjectHandler else {
            fatalError("putObjectHandler not configured")
        }

        return try await handler(input)
    }

    func listObjectsV2(_ input: S3.ListObjectsV2Request, logger: Logger) async throws -> S3
        .ListObjectsV2Output {
        listObjectsV2Calls.append(input)
        guard let handler = listObjectsV2Handler else {
            fatalError("listObjectsV2Handler not configured")
        }

        return try await handler(input)
    }

    func deleteObject(_ input: S3.DeleteObjectRequest, logger: Logger) async throws -> S3.DeleteObjectOutput {
        deleteObjectCalls.append(input)
        guard let handler = deleteObjectHandler else {
            fatalError("deleteObjectHandler not configured")
        }

        return try await handler(input)
    }

    func shutdownClient() async throws {}
    func syncShutdownClient() throws {}
}

// MARK: - Helpers

extension MockS3Service {
    /// Creates a GetObjectOutput with the given data as body.
    static func makeGetObjectOutput(data: Data) -> S3.GetObjectOutput {
        let buffer = ByteBuffer(data: data)
        return S3.GetObjectOutput(body: .init(buffer: buffer))
    }

    /// Creates a GetObjectOutput with an empty body.
    static func makeGetObjectOutputEmpty() -> S3.GetObjectOutput {
        S3.GetObjectOutput(body: .init(buffer: ByteBuffer()))
    }

    /// Creates a ListObjectsV2Output with the given keys.
    static func makeListOutput(
        keys: [String],
        isTruncated: Bool = false,
        continuationToken: String? = nil
    ) -> S3.ListObjectsV2Output {
        let contents = keys.map { S3.Object(key: $0) }
        return S3.ListObjectsV2Output(
            contents: contents,
            continuationToken: continuationToken,
            isTruncated: isTruncated
        )
    }

    /// Creates a PutObjectOutput.
    static func makePutObjectOutput() -> S3.PutObjectOutput {
        S3.PutObjectOutput()
    }

    /// Creates a DeleteObjectOutput.
    static func makeDeleteObjectOutput() -> S3.DeleteObjectOutput {
        S3.DeleteObjectOutput()
    }
}
