# Test File Organization

One test file per type-under-test, named `<TypeName>Tests.swift`. Group related `@Test` functions with `@Suite` inside the file.

```swift
// Tests/RemoteFilesStorageTests/RemoteFilesStorageFactoryTests.swift
import Testing
@testable import RemoteFilesStorage

@Suite("RemoteFilesStorageFactory")
struct RemoteFilesStorageFactoryTests {
    @Test func awsThrowsWhenHostMissing() throws { ... }
    @Test func awsFallsBackToEnvironment() throws { ... }
}
```

- File name: `<TypeName>Tests.swift`
- One top-level `@Suite` per file, named after the type under test
- Do NOT append new tests to `RemoteFilesStorageTests.swift` — create a new file
- Split into multiple files when a single type has many distinct behaviors (e.g. `RemoteFilesStorageFactory+AWSTests.swift`)
