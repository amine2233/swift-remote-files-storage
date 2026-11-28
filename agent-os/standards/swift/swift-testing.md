# Swift Testing for New Tests

All new unit and integration tests use Swift Testing (`@Test`, `#expect`, `#require`). XCTest only remains for categories Swift Testing doesn't cover well (performance, UI).

```swift
import Testing
@testable import RemoteFilesStorage

@Test
func factoryThrowsWhenHostMissing() throws {
    #expect(throws: RemoteStorageError.self) {
        try RemoteFilesStorageFactory.aws(
            host: nil, accessKeyID: "k", secretKey: "s", bucket: "b"
        )
    }
}
```

- Unit + integration tests: Swift Testing only
- Performance tests (`XCTMetric`, `measure`) and UI tests (`XCUIApplication`): XCTest still allowed
- Do not extend `Tests/RemoteFilesStorageTests/RemoteFilesStorageTests.swift` — it's an XCTest placeholder kept only so the test target compiles
- Prefer `#expect` for non-fatal assertions, `#require` when a failed check must stop the test
