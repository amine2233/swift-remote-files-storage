# Protocol Default Arguments via Extension

Protocol requirements declare the full signature (no defaults). Default values are supplied once in a protocol extension that forwards to the requirement.

```swift
public protocol RemoteFilesStorage: Sendable {
    func ls(key: String?) throws -> [String]
    func ls(key: String?) async throws -> [String]
}

extension RemoteFilesStorage {
    public func ls(key: String? = nil) throws -> [String] {
        try ls(key: key)
    }

    public func ls(key: String? = nil) async throws -> [String] {
        try await ls(key: key)
    }
}
```

- Swift protocol requirements can't carry default argument values — the extension is the only way to expose them
- Write the default once; implementers only satisfy the full-form requirement
- The extension method must forward directly to the requirement (no extra logic) so every backend goes through its own implementation
