# Argument Label Vocabulary

Reuse these labels exactly across all storage operations. Backend-specific extensions may introduce new labels when domain terminology differs.

| Label   | Meaning                                     |
|---------|---------------------------------------------|
| `key:`  | Remote object identifier (path in storage)  |
| `path:` | Local filesystem source path                |
| `into:` | Destination (remote key or local path)      |
| `data:` | Raw payload (`Data`)                        |
| `acl:`  | Access control (`ACL`)                      |

```swift
func get(key: String) async throws -> Data
func get(key: String, into: String) async throws
func put(key: String, data: Data, acl: ACL) async throws
func put(path: String, into: String, acl: ACL) async throws
func ls(key: String?) async throws -> [String]
func delete(key: String) async throws
```

- Labels on the core protocol are strict — do not rename across backends
- `into:` is always the destination, regardless of direction (upload or download)
- New backend-specific methods may add new labels when the concept doesn't map (e.g. `bucket:`, `region:`)
