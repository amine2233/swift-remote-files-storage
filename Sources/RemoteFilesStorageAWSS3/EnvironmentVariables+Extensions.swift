import Foundation
import RemoteFilesStorage

/// A namespace enum for accessing AWS-related environment variables.
///
/// Provides convenient access to environment-configured AWS credentials, settings,
/// and defaults used by services such as S3.
extension EnvironmentVariables {
    /// The AWS access key ID from the environment (`AWS_ACCESS_KEY_ID`).
    public static var awsAccessKeyID: String? {
        ProcessInfo.processInfo.environment["AWS_ACCESS_KEY_ID"]
    }

    /// The AWS secret access key from the environment (`AWS_SECRET_ACCESS_KEY`).
    public static var awsSecretAccessKey: String? {
        ProcessInfo.processInfo.environment["AWS_SECRET_ACCESS_KEY"]
    }

    /// The AWS region from the environment (`AWS_REGION`), or `"us-west-2"` if not set.
    public static var awsRegion: String {
        ProcessInfo.processInfo.environment["AWS_REGION"] ?? "us-west-2"
    }

    /// The name of the AWS S3 bucket (`AWS_BUCKET_NAME`).
    public static var awsBucketName: String? {
        ProcessInfo.processInfo.environment["AWS_BUCKET_NAME"]
    }

    /// The AWS S3 client timeout in seconds (`AWS_S3_CLIENT_TIMEOUT`), defaults to `120` if not set or
    /// invalid.
    public static var awsS3Clienttimeout: TimeInterval? {
        Double(ProcessInfo.processInfo.environment["AWS_S3_CLIENT_TIMEOUT"] ?? "120")
    }

    /// The AWS S3 endpoint URL (`AWS_S3_ENDPOINT`), defaults to `https://s3.amazonaws.com` if not set.
    public static var awsS3Endpoint: URL? {
        URL(string: ProcessInfo.processInfo.environment["AWS_S3_ENDPOINT"] ?? "https://s3.amazonaws.com")
    }
}
