# All Errors Are Sendable

Every error type declares `: Error, Sendable`. No exceptions.

```swift
public struct RemoteStorageError: Error, Sendable, Hashable {
    public let kind: Kind
    public let detail: String
    public let solution: String?
    // ...
}
```

- Errors propagate through `throws` from both sync and async code — `Sendable` guarantees they cross isolation domains safely
- Applies to both struct and enum errors
- Any associated values / stored fields on the error must also be `Sendable` (strings, value types — fine; reference types — wrap or avoid)
