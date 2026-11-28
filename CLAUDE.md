# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Swift 6.0 SPM package that exposes a generic `RemoteFilesStorage` protocol for remote object storage (get/put/ls/delete) with an AWS S3 / MinIO implementation. Supports iOS 16+, macOS 13+, tvOS 16+, watchOS 9+, visionOS 1+ and Linux (Swift 6.0 and 6.1 are exercised in CI).

## Architecture

Three targets with a strict layering:

- **`RemoteFilesStorage`** (`Sources/RemoteFilesStorage/`) — pure, dependency-free core. Defines:
  - `RemoteFilesStorage` protocol (sync + async variants for every op).
  - `FileManagerStorage` protocol abstracting `FileManager` (used for injecting fakes and the `contentsOfDirectoryRecursively` helper implemented on `FileManager`).
  - `RemoteFilesOptions`, `ACL`, `RemoteStorageError`.
  - Empty `RemoteFilesStorageFactory` enum + empty `EnvironmentVariables` enum — both are extension points populated by implementation targets.

- **`RemoteFilesStorageAWSS3`** (`Sources/RemoteFilesStorageAWSS3/`) — S3 implementation on top of Soto. Key points:
  - `RemoteFilesStorageAWSS3` is `internal`; construction goes through `RemoteFilesStorageFactory.aws(...)` (extension on the core factory), which falls back to `EnvironmentVariables` (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_REGION`, `AWS_BUCKET_NAME`, `AWS_S3_ENDPOINT`, `AWS_S3_CLIENT_TIMEOUT`) via another extension on the core `EnvironmentVariables`.
  - `put(path:into:)` / `get(key:into:)` auto-detect file vs. directory (directory when `basenameWithoutExt` is empty or `originPath.isFile` is false) and walk/upload recursively using tuist's `Path` (`AbsolutePath`/`RelativePath`). The async variants parallelize via `withThrowingTaskGroup`.
  - `ServiceMiddlewareFactory.default()` returns `RemoteFilesStorageRequestMiddleware`, an `AWSServiceMiddleware` that rewrites the URL for virtual-hosted-style S3 (`s3-<region>.amazonaws.com`) on GET, strips the bucket prefix from the path on non-GET against `amazonaws.com` hosts, and injects `Content-MD5` for `PutObject`. Opt in via `needMiddleware: true`.
  - The AWS client is shut down in `deinit` via `s3.client.syncShutdown()`.

- **`demo`** (`Sources/demo/`) — `swift-argument-parser` CLI (`sc` subcommand with `ls`/`get`/`get-into`/`put`/`delete`) that exercises the factory.

When adding a new storage backend, mirror the AWS target: keep the implementation type internal, add a factory method as an extension on `RemoteFilesStorageFactory`, and expose env vars as extensions on `EnvironmentVariables` in the new target.

## Dependencies

`soto` (S3 client), `swift-crypto` (MD5 for the middleware), tuist `Path` (path manipulation), `swift-argument-parser` (demo only). Do not add dependencies without checking first.

## Common Commands

Most tooling runs through `mise` + `mint` + the internal `executor` CLI. The `Makefile` is the entry point.

```bash
make build              # swift build
make test               # swift test --enable-code-coverage + executor reports
make format             # executor format .
make check_format       # format then `git diff --exit-code` (what CI runs)
make check_code         # swiftlint via executor
make check_documentation
make build_documentation HOSTING_BASE_PATH=...   # DocC
make build_linux / test_linux                    # same on swift:latest Docker image
```

Plain Swift works too when tooling isn't available:

```bash
swift build
swift test
swift test --filter RemoteFilesStorageTests.testExample   # single test
swift run demo sc ls --bucket my-bucket --region us-west-2
```

Bootstrap on a fresh checkout: `make mint_bootstrap` (runs `mise install` then `mint bootstrap` from `Mintfile`). `mise.toml` pins `mint 0.17.5` and `swiftlint 0.57.1`.

## Testing

`Tests/RemoteFilesStorageTests/` currently contains a placeholder XCTest. **Any new tests must be written with Swift Testing (`@Test`, `#expect`)** per the global rules — do not extend the XCTest file; add new `@Test` functions in new files instead.

## CI / Release

`.gitlab-ci.yml` pulls shared GitLab CI components (`gitlab-ci-spm`, `gitlab-ci-spm-semantic-release`, `gitlab-ci-spm-pages`) and runs the Linux matrix on Swift 6.0 and 6.1. MR titles are checked (must follow Conventional Commits). Releases are driven by `releaserc.yml` + `bumpversion.sh`, which rewrites the `from: "x.y.z"` line in `README.md` — bump that version there when preparing a release-related change.
