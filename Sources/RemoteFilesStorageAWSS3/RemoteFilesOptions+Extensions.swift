import RemoteFilesStorage
import SotoS3

extension RemoteFilesOptions: Sendable {
    /// The `Region` object created from the optional string `region`.
    /// Used for AWS client configuration if region is set.
    var awsRegion: Region? {
        region.map(Region.init(rawValue:))
    }
}
