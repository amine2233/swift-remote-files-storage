# Factory Methods with Environment Fallback

Factory methods take every configuration value as an optional parameter, falling back to `EnvironmentVariables.xxx`. Throw `RemoteStorageError.missingOption` with the option name when a required value is missing.

```swift
extension RemoteFilesStorageFactory {
    public static func aws(
        host: URL?,
        accessKeyID: String?,
        secretKey: String?,
        bucket: String?,
        timeout: TimeInterval? = nil,
        region: String? = nil
    ) throws -> any RemoteFilesStorage {
        guard let host = host ?? EnvironmentVariables.awsS3Endpoint else {
            throw RemoteStorageError.missingOption(name: "host", message: "Not found AWS S3 endpoint.")
        }
        guard let accessKeyID = accessKeyID ?? EnvironmentVariables.awsAccessKeyID else {
            throw RemoteStorageError.missingOption(name: "accessKeyID", message: "Not found AWS Access Key ID.")
        }
        // ...
    }
}
```

- Required values: `guard let x = x ?? EnvironmentVariables.x else { throw ... }`
- Optional values with a default: `x ?? EnvironmentVariables.x ?? <literal default>`
- The `name:` in the error matches the parameter label so callers know which arg/env var is missing
- Supports both explicit-arg callers (CLI, tests) and env-driven callers (server processes, 12-factor)
