# Error Structs with Static Factory

Use a `struct` (not an `enum`) for errors. Keep `init` internal; expose static factory methods as the only public construction path. Include `kind`, `detail`, and an optional `solution` hint.

```swift
public struct RemoteStorageError: Error, Sendable, Hashable {
    public let kind: Kind
    public let detail: String
    public let solution: String?

    public enum Kind: Sendable, Hashable {
        case notFound, invalidPath, emptyData, missingOption
    }

    init(kind: Kind, detail: String, solution: String? = nil) {
        self.kind = kind
        self.detail = detail
        self.solution = solution
    }

    public static func notFound(_ key: String) -> Self {
        .init(kind: .notFound, detail: "Key '\(key)' not found.", solution: "Verify the key exists with `ls()`.")
    }

    public static func missingOption(name: String, message: String) -> Self {
        .init(kind: .missingOption, detail: message, solution: "Set the '\(name)' parameter or its environment variable.")
    }
}

// Usage
throw RemoteStorageError.missingOption(name: "host", message: "Not found AWS S3 endpoint.")
```

- `init` is internal — callers must go through static factories
- `kind` enables programmatic matching (`error.kind == .notFound`)
- `detail` is human-readable; `solution` is actionable guidance for the caller
- `Hashable` conformance enables use in sets and as dictionary keys
