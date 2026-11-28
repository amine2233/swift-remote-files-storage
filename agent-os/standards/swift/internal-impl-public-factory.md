# Internal Implementation, Public Factory

Storage backends are `internal` types. The only public entry point is a factory method that returns the protocol.

```swift
// Internal — not visible to library consumers
final class RemoteFilesStorageAWSS3: RemoteFilesStorage, Sendable {
    init(host: URL, accessKeyID: String, secretKey: String, bucket: String, ...) { ... }
}

// Public — the only way to construct a backend
extension RemoteFilesStorageFactory {
    public static func aws(...) throws -> any RemoteFilesStorage {
        RemoteFilesStorageAWSS3(host: host, ...)
    }
}
```

- Consumers depend on `any RemoteFilesStorage`, never on a concrete backend type
- All validation/env fallback lives in the factory; the `init` stays trivial
- Return type is always `any RemoteFilesStorage` (the protocol), never the concrete class
- When adding a new backend, mirror this layout: internal impl + factory extension
