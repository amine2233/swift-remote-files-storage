# Dual Sync + Async Protocol Requirements

Every protocol operation declares both a `throws` and an `async throws` variant. Implementers must provide both.

```swift
public protocol RemoteFilesStorage: Sendable {
    func get(key: String) throws -> Data
    func get(key: String) async throws -> Data

    func put(key: String, data: Data, acl: ACL) throws
    func put(key: String, data: Data, acl: ACL) async throws

    func ls(key: String?) throws -> [String]
    func ls(key: String?) async throws -> [String]

    func delete(key: String) throws
    func delete(key: String) async throws
}
```

- Sync variants serve CLI/script callers and Linux/server contexts where async entry points are awkward
- Async variants serve app code and any caller already in an async context
- Keep signatures identical apart from `async` — same labels, same argument order, same return type
- Implementers should NOT forward one to the other blindly (sync calling `Task { await ... }.wait()` deadlocks); implement each natively
