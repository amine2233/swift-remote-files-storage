# Empty Enum Namespaces

Core declares empty enums as extension points; implementation modules add members via extensions.

```swift
// In core module
public enum RemoteFilesStorageFactory: Sendable {}
public enum EnvironmentVariables {}

// In backend module
extension RemoteFilesStorageFactory {
    public static func aws(...) throws -> any RemoteFilesStorage { ... }
}

extension EnvironmentVariables {
    public static let awsAccessKeyID: String? = ProcessInfo.processInfo.environment["AWS_ACCESS_KEY_ID"]
}
```

- Keeps Dependency Inversion: core has no knowledge of concrete backends
- Use `enum` (not `struct`/`class`) — empty cases make it non-instantiable
- Mark the namespace `Sendable` when it will be used from concurrent contexts
- Never add stored state to these — they are pure namespaces
