import Logging
import SotoCore
import SotoS3

/// Protocol abstracting the S3 operations used by `RemoteFilesStorageAWSS3`.
///
/// Soto's `S3` struct conforms to this out of the box. The protocol exists to
/// enable injecting a mock in unit tests.
protocol S3Service: Sendable {
    func getObject(_ input: S3.GetObjectRequest, logger: Logger) async throws -> S3.GetObjectOutput
    func putObject(_ input: S3.PutObjectRequest, logger: Logger) async throws -> S3.PutObjectOutput
    func listObjectsV2(_ input: S3.ListObjectsV2Request, logger: Logger) async throws -> S3
        .ListObjectsV2Output
    func deleteObject(_ input: S3.DeleteObjectRequest, logger: Logger) async throws -> S3.DeleteObjectOutput
    func shutdownClient() async throws
    func syncShutdownClient() throws
}

extension S3Service {
    func getObject(_ input: S3.GetObjectRequest) async throws -> S3.GetObjectOutput {
        try await getObject(input, logger: AWSClient.loggingDisabled)
    }

    func putObject(_ input: S3.PutObjectRequest) async throws -> S3.PutObjectOutput {
        try await putObject(input, logger: AWSClient.loggingDisabled)
    }

    func listObjectsV2(_ input: S3.ListObjectsV2Request) async throws -> S3.ListObjectsV2Output {
        try await listObjectsV2(input, logger: AWSClient.loggingDisabled)
    }

    func deleteObject(_ input: S3.DeleteObjectRequest) async throws -> S3.DeleteObjectOutput {
        try await deleteObject(input, logger: AWSClient.loggingDisabled)
    }
}

extension S3: S3Service {
    func shutdownClient() async throws {
        try await client.shutdown()
    }

    func syncShutdownClient() throws {
        try client.syncShutdown()
    }
}
