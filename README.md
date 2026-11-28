# Remote Files Storage

A Swift 6.0 SPM package that provides a generic `RemoteFilesStorage` protocol for remote object storage (get/put/ls/delete) with an AWS S3 implementation. Supports iOS 16+, macOS 13+, tvOS 16+, watchOS 9+, visionOS 1+ and Linux.

## Installation

Add this package to your `Package.swift`:

```swift
dependencies: [
    .package(
        url: "https://github.com/amine2233/swift-remote-files-storage.git", from: "1.0.1"
    )
],
targets: [
    .target(name: "App", dependencies: [
        .product(name: "RemoteFilesStorage", package: "swift-remote-files-storage"),
        .product(name: "RemoteFilesStorageAWSS3", package: "swift-remote-files-storage"),
    ])
]
```

Import in your code:

```swift
import RemoteFilesStorage
import RemoteFilesStorageAWSS3
```

## Usage

### Creating an S3 storage instance

Use the factory method — it falls back to environment variables for any `nil` parameter:

```swift
let storage = try RemoteFilesStorageFactory.aws(
    host: nil,          // fallback: AWS_S3_ENDPOINT
    accessKeyID: nil,   // fallback: AWS_ACCESS_KEY_ID
    secretKey: nil,     // fallback: AWS_SECRET_ACCESS_KEY
    bucket: nil,        // fallback: AWS_BUCKET_NAME
    region: nil         // fallback: AWS_REGION (default: "us-west-2")
)
```

### Operations

```swift
// List objects
let keys = try await storage.ls()
let filtered = try await storage.ls(key: "prefix/")

// Upload data
try await storage.put(key: "path/to/file.txt", data: fileData)

// Upload a local file or directory
try await storage.put(path: "/local/file.txt", into: "remote/file.txt")

// Download data
let data = try await storage.get(key: "path/to/file.txt")

// Download to local path
try await storage.get(key: "remote/file.txt", into: "local/file.txt")

// Delete
try await storage.delete(key: "path/to/file.txt")

// Shutdown (call before releasing the instance)
try await storage.shutdown()
```

All operations are available in both sync (`throws`) and async (`async throws`) variants.

### ACL (optional)

By default, no ACL header is sent (the bucket's default ownership rules apply). To set an explicit ACL:

```swift
try await storage.put(key: "file.txt", data: data, acl: .publicRead)
```

Available ACL values: `.ownerRead`, `.ownerFullControl`, `.publicRead`, `.publicReadWrite`.

> **Note:** Setting an ACL requires the `s3:PutObjectAcl` permission. If your bucket uses "Bucket owner enforced" ownership (the default for new buckets), ACL headers are rejected — omit the `acl` parameter in that case.

## AWS S3 Setup

### Environment variables

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `AWS_ACCESS_KEY_ID` | Yes | — | IAM access key |
| `AWS_SECRET_ACCESS_KEY` | Yes | — | IAM secret key |
| `AWS_REGION` | No | `us-west-2` | AWS region |
| `AWS_BUCKET_NAME` | Yes | — | S3 bucket name |
| `AWS_S3_ENDPOINT` | No | `https://s3.amazonaws.com` | S3 endpoint URL |
| `AWS_S3_CLIENT_TIMEOUT` | No | `120` | Client timeout in seconds |

### Minimum IAM policy

```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "s3:GetObject",
                "s3:PutObject",
                "s3:ListBucket",
                "s3:DeleteObject"
            ],
            "Resource": [
                "arn:aws:s3:::<YOUR_BUCKET_NAME>",
                "arn:aws:s3:::<YOUR_BUCKET_NAME>/*"
            ]
        }
    ]
}
```

> **Important:** Both the bucket ARN (`arn:aws:s3:::bucket`) and object ARN (`arn:aws:s3:::bucket/*`) are required. `s3:ListBucket` applies to the bucket resource, while the other actions apply to the object resource.

If you need to set ACLs on uploaded objects, add `s3:PutObjectAcl`:

```json
"Action": [
    "s3:GetObject",
    "s3:PutObject",
    "s3:PutObjectAcl",
    "s3:ListBucket",
    "s3:DeleteObject"
]
```

### Using with MinIO

MinIO is S3-compatible and works with the same API. Set the endpoint to your MinIO server:

```bash
export AWS_S3_ENDPOINT=http://localhost:9000
export AWS_ACCESS_KEY_ID=minioadmin
export AWS_SECRET_ACCESS_KEY=minioadmin
export AWS_REGION=us-east-1
export AWS_BUCKET_NAME=my-bucket
```

No IAM policy is needed for MinIO — access is controlled by MinIO's own user/policy system.

## CLI (demo)

The package includes a CLI tool for testing and ad-hoc operations:

```bash
swift run demo sc ls
swift run demo sc put ./local-file.txt
swift run demo sc get remote/file.txt
swift run demo sc get-into remote/file.txt
swift run demo sc delete remote/file.txt
```

Options can be passed as flags or via environment variables:

```bash
swift run demo sc ls \
    --endpoint https://s3.eu-west-1.amazonaws.com \
    --access-key-id AKIAXXXXXXXX \
    --secret-key XXXXXXXX \
    --bucket my-bucket \
    --region eu-west-1
```

## Functional tests

Run the full CRUD test suite against a real S3 server:

```bash
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
export AWS_REGION=...
export AWS_BUCKET_NAME=...
export AWS_S3_ENDPOINT=...

make functional_test
# or
./scripts/functional-tests.sh
```

## Development

Tooling is pinned in `mise.toml`; the `Makefile` targets are thin wrappers around `mise run <task>`.

```bash
mise install            # install assay + executor
make build              # swift build
make test               # swift test
make test_coverage      # swift test with a coverage report
make test_ios           # tests on an iPhone simulator
make build_platforms    # build for iOS, tvOS, watchOS and macOS
make format             # format code
make check_format       # format + verify no changes
make lint               # code + documentation lint
make functional_test    # run functional tests against S3
```

## CI / Release

GitHub Actions reuse the shared workflows from [`amine2233/ci-shared`](https://github.com/amine2233/ci-shared):

- `ci.yml`: lint and PR title check (pull requests), tests on macOS and Linux, iOS simulator tests and Apple platform builds.
- `pages.yml`: DocC published to GitHub Pages.
- `release.yml`: semantic release from Conventional Commits (tag, GitHub release, `CHANGELOG.md`).

## Links

- [How to Set Up Access Credentials for Your AWS S3 Buckets](https://www.linkedin.com/pulse/how-set-up-access-credentials-your-aws-s3-buckets-joy-oluebube-joel-yrfte)
