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

All tooling is pinned in `mise.toml` (`assay` for format/lint, `executor` for coverage, docs and release). Every CI step is a `mise run <task>`; the `Makefile` targets are thin wrappers around those tasks.

```bash
make build              # swift build
make test               # mise run test (swift test)
make test_coverage      # mise run test-coverage (executor reports, macOS only)
make test_ios           # mise run test-ios (first available iPhone simulator)
make build_platforms    # mise run build-platforms (iOS, tvOS, watchOS, macOS)
make format             # mise run format (assay format .)
make check_format       # format then `git diff --exit-code`
make lint               # mise run lint (assay linter code + documentation)
make build_documentation HOSTING_BASE_PATH=...   # DocC into ./public
make build_linux / test_linux                    # same on swift:latest Docker image
```

Plain Swift works too when tooling isn't available:

```bash
swift build
swift test
swift test --filter RemoteFilesStorageTests.testExample   # single test
swift run demo sc ls --bucket my-bucket --region us-west-2
```

Bootstrap on a fresh checkout: `mise install` (or `make mise_install`). Soto does not build for visionOS, so `build-platforms` skips it.

## Testing

`Tests/RemoteFilesStorageTests/` currently contains a placeholder XCTest. **Any new tests must be written with Swift Testing (`@Test`, `#expect`)** per the global rules — do not extend the XCTest file; add new `@Test` functions in new files instead.

## CI / Release

GitHub Actions in `.github/workflows/` call the reusable workflows of `amine2233/ci-shared` (pinned to a tag, bumped by Dependabot): `ci.yml` (lint + PR title check on pull requests, `mise run test` on macOS and Linux, plus an `apple-platforms` job running `test-ios` and `build-platforms`), `pages.yml` (DocC to GitHub Pages) and `release.yml` (semantic release). Never put build/test commands in workflow YAML — change the `mise.toml` task body instead, and keep task names stable. PR titles must follow Conventional Commits. Releases are driven by `releaserc.yml` + `bumpversion.sh`, which rewrites the `from: "x.y.z"` line in `README.md` — bump that version there when preparing a release-related change.
