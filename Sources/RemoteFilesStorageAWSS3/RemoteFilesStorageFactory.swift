import Foundation
import RemoteFilesStorage

extension RemoteFilesStorageFactory {
    /// Create a new `RemoteFilesStorage` for aws s3 or minio
    public static func aws(
        host: URL?,
        accessKeyID: String?,
        secretKey: String?,
        bucket: String?,
        timeout: TimeInterval? = nil,
        region: String? = nil,
        needMiddleware: Bool = false
    ) throws -> any RemoteFilesStorage {
        guard let host = host ?? EnvironmentVariables.awsS3Endpoint else {
            throw RemoteStorageError.missingOption(
                name: "host",
                message: "Not found AWS S3 endpoint.",
                solution: "Pass the `host` parameter or set the `AWS_S3_ENDPOINT` environment variable. Example: `export AWS_S3_ENDPOINT=https://s3.eu-west-1.amazonaws.com`"
            )
        }
        guard let accessKeyID = accessKeyID ?? EnvironmentVariables.awsAccessKeyID else {
            throw RemoteStorageError.missingOption(
                name: "accessKeyID",
                message: "Not found AWS Access Key ID.",
                solution: "Pass the `accessKeyID` parameter or set the `AWS_ACCESS_KEY_ID` environment variable. Example: `export AWS_ACCESS_KEY_ID=AKIAXXXXXXXXXXXXXXXX`"
            )
        }
        guard let secretKey = secretKey ?? EnvironmentVariables.awsSecretAccessKey else {
            throw RemoteStorageError.missingOption(
                name: "secretKey",
                message: "Not found AWS Secret Key.",
                solution: "Pass the `secretKey` parameter or set the `AWS_SECRET_ACCESS_KEY` environment variable. Example: `export AWS_SECRET_ACCESS_KEY=your-secret-key`"
            )
        }
        guard let bucket = bucket ?? EnvironmentVariables.awsBucketName else {
            throw RemoteStorageError.missingOption(
                name: "bucket",
                message: "Not found AWS Bucket Name.",
                solution: "Pass the `bucket` parameter or set the `AWS_BUCKET_NAME` environment variable. Example: `export AWS_BUCKET_NAME=my-bucket`"
            )
        }

        return RemoteFilesStorageAWSS3(
            host: host,
            accessKeyID: accessKeyID,
            secretKey: secretKey,
            bucket: bucket,
            options: .options(
                timeout: timeout ?? EnvironmentVariables.awsS3Clienttimeout ?? 120,
                region: region ?? EnvironmentVariables.awsRegion
            ),
            middleware: needMiddleware ? ServiceMiddlewareFactory.default() : nil
        )
    }
}
