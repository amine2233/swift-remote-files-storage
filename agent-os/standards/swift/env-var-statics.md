# Environment Variable Statics

Expose env variables as `static let` on `EnvironmentVariables` extensions. Read from `ProcessInfo.processInfo.environment[...]` at type load.

```swift
extension EnvironmentVariables {
    // Required (optional String?, factory handles missing)
    public static let awsAccessKeyID: String? = ProcessInfo.processInfo.environment["AWS_ACCESS_KEY_ID"]

    // With literal default (non-optional)
    public static let awsRegion: String = ProcessInfo.processInfo.environment["AWS_REGION"] ?? "us-west-2"

    // With typed parsing + default
    public static let awsS3Clienttimeout: TimeInterval? = Double(
        ProcessInfo.processInfo.environment["AWS_S3_CLIENT_TIMEOUT"] ?? "120"
    )
}
```

- Use `static let` (never `var`) — env is snapshotted once at load, not re-read
- Name the Swift property in camelCase mirroring the env key (`AWS_ACCESS_KEY_ID` → `awsAccessKeyID`)
- Parse at the declaration site for non-String types (TimeInterval, URL, Int)
- Decide optionality per variable: `String?` when the factory must handle missing, non-optional when a sensible literal default exists
