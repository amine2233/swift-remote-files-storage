import SotoCore

/// A factory for producing service middleware components.
///
/// Middleware allows customization of requests to AWS services by injecting behavior
/// such as logging, retry policies, or request modifications.
///
/// In Soto v7+, the built-in `S3Middleware` already handles virtual-hosted-style URL
/// rewriting, CreateBucket fixup, and checksum headers. This factory is preserved as
/// an extension point for future custom middleware needs.
enum ServiceMiddlewareFactory {
    /// Returns the default middleware used for remote file storage requests.
    ///
    /// Soto v7's S3 service automatically applies its own `S3Middleware` for URL
    /// rewriting and request fixups. No additional custom middleware is needed.
    static func `default`() -> (any AWSMiddlewareProtocol)? {
        nil
    }
}
