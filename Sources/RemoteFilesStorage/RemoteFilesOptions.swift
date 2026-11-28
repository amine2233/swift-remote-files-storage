import Foundation

/// A configuration structure used to customize remote file storage behavior.
///
/// Includes options such as timeout duration, AWS region, and any middleware used in requests.
public struct RemoteFilesOptions: Sendable {
    /// The timeout interval for network requests.
    public var timeout: TimeInterval

    /// The AWS region used for the remote file service (e.g., `"us-west-2"`).
    public var region: String?

    /// The default remote file options with a 120-second timeout, no region, and no middleware.
    public static let `default` = RemoteFilesOptions.options()

    /// Creates a new instance of `RemoteFilesOptions` with optional configuration values.
    ///
    /// - Parameters:
    ///   - timeout: The request timeout duration in seconds. Default is `120`.
    ///   - region: The AWS region to use (optional).
    /// - Returns: A configured `RemoteFilesOptions` instance.
    public static func options(
        timeout: TimeInterval = 120,
        region: String? = nil
    ) -> RemoteFilesOptions {
        RemoteFilesOptions(
            timeout: timeout,
            region: region
        )
    }
}
