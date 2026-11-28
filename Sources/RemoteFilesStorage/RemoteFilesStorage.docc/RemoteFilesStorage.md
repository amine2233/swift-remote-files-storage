# ``RemoteFilesStorage``

A generic protocol for remote object storage with an AWS S3 implementation.

## Overview

Remote Files Storage provides a protocol-based abstraction for remote file operations (get, put, list, delete) with both synchronous and asynchronous variants. The AWS S3 implementation supports standard S3 and MinIO-compatible endpoints.

### Creating a storage instance

Use the factory method, which falls back to environment variables for any unset parameter:

```swift
import RemoteFilesStorage
import RemoteFilesStorageAWSS3

let storage = try RemoteFilesStorageFactory.aws(
    host: nil,
    accessKeyID: nil,
    secretKey: nil,
    bucket: nil
)
```

### Performing operations

```swift
// Upload
try await storage.put(key: "photos/cat.jpg", data: imageData)

// List
let keys = try await storage.ls(key: "photos/")

// Download
let data = try await storage.get(key: "photos/cat.jpg")

// Delete
try await storage.delete(key: "photos/cat.jpg")

// Shutdown when done
try await storage.shutdown()
```

## Topics

### Protocol

- ``RemoteFilesStorage``
- ``FileManagerStorage``

### Configuration

- ``RemoteFilesStorageFactory``
- ``RemoteFilesOptions``
- ``EnvironmentVariables``

### Types

- ``ACL``
- ``RemoteStorageError``
