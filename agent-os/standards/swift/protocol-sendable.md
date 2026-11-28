# Public Protocols Are Sendable

Every public protocol declares `: Sendable`. Swift 6 strict concurrency is non-negotiable in this codebase.

```swift
public protocol RemoteFilesStorage: Sendable {
    func get(key: String) async throws -> Data
    // ...
}

public protocol FileManagerStorage: Sendable {
    // ...
}
```

- No exceptions — if you're adding a public protocol, add `: Sendable`
- Implementations must also be `Sendable` (typically `final class X: Sendable` or `struct`)
- For third-party types that can't be changed, use `@retroactive @unchecked Sendable` at the module boundary (example: `extension FileManager: @retroactive @unchecked Sendable {}`)
- Associated values and parameters on `Sendable` protocols must themselves be `Sendable`
