import ArgumentParser
import Foundation
import Path
import RemoteFilesStorage
import RemoteFilesStorageAWSS3

@main
struct Demo: ParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "A Swift command-line tool",
        subcommands: [
            StorageClient.self
        ]
    )
}

struct StorageClient: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "sc",
        abstract: "The storage client",
        discussion: "",
        subcommands: [
            LS.self,
            Get.self,
            Delete.self,
            Put.self,
            GetInto.self
        ]
    )

    struct Options: ParsableArguments {
        @Option(
            help: "The AWS S3 endpoint.",
            transform: URL.init(
                string:
            )
        )
        var endpoint: URL?

        @Option(
            help: "The AWS S3 Access Key ID."
        )
        var accessKeyID: String?

        @Option(
            help: "The AWS S3 Secret Key."
        )
        var secretKey: String?

        @Option(
            help: "The AWS S3 Bucket Name. The root folder."
        )
        var bucket: String?

        @Option(
            help: "The AWS Client S3 timeout.",
            transform: TimeInterval.init
        )
        var clientTimeout: TimeInterval?

        @Option(
            help: "The AWS S3 region."
        )
        var region: String?

        @Flag(
            help: "Enable AWS middleware need."
        )
        var needMiddleware: Bool = false

        @Flag(
            help: """
            See some additional information
            """
        )
        var verbose: Bool = false
    }

    func run() throws {}

    private struct LS: ParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "ls",
            abstract: "List objects in a bucket."
        )

        @OptionGroup
        var options: Options

        func run() throws {
            let remote = try RemoteFilesStorageFactory.aws(
                host: options.endpoint,
                accessKeyID: options.accessKeyID,
                secretKey: options.secretKey,
                bucket: options.bucket,
                timeout: options.clientTimeout,
                region: options.region,
                needMiddleware: options.needMiddleware
            )
            let result = try remote.ls()
            result.forEach { print($0) }
        }
    }

    private struct Get: ParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "get",
            abstract: "List objects in a bucket."
        )

        @Argument
        var key: String

        @OptionGroup
        var options: Options

        func run() throws {
            let remote = try RemoteFilesStorageFactory.aws(
                host: options.endpoint,
                accessKeyID: options.accessKeyID,
                secretKey: options.secretKey,
                bucket: options.bucket,
                timeout: options.clientTimeout,
                region: options.region,
                needMiddleware: options.needMiddleware
            )
            let result = try remote.get(key: key)
            result.forEach { print($0) }
        }
    }

    private struct GetInto: ParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "get-into",
            abstract: "List objects in a bucket."
        )

        @Argument
        var key: String

        @OptionGroup
        var options: Options

        func run() throws {
            let remote = try RemoteFilesStorageFactory.aws(
                host: options.endpoint,
                accessKeyID: options.accessKeyID,
                secretKey: options.secretKey,
                bucket: options.bucket,
                timeout: options.clientTimeout,
                region: options.region,
                needMiddleware: options.needMiddleware
            )
            try remote.get(key: key, into: key)
        }
    }

    private struct Put: ParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "put",
            abstract: "List objects in a bucket."
        )

        @Argument(
            help: "The file to upload",
            completion: .file()
        )
        var path: String

        @OptionGroup
        var options: Options

        func run() throws {
            let remote = try RemoteFilesStorageFactory.aws(
                host: options.endpoint,
                accessKeyID: options.accessKeyID,
                secretKey: options.secretKey,
                bucket: options.bucket,
                timeout: options.clientTimeout,
                region: options.region,
                needMiddleware: options.needMiddleware
            )
            try remote.put(path: path, into: path)
        }
    }

    private struct Delete: ParsableCommand {
        static let configuration = CommandConfiguration(
            commandName: "delete",
            abstract: "List objects in a bucket."
        )

        @Argument
        var key: String

        @OptionGroup
        var options: Options

        func run() throws {
            let remote = try RemoteFilesStorageFactory.aws(
                host: options.endpoint,
                accessKeyID: options.accessKeyID,
                secretKey: options.secretKey,
                bucket: options.bucket,
                timeout: options.clientTimeout,
                region: options.region,
                needMiddleware: options.needMiddleware
            )
            try remote.delete(key: key)
        }
    }
}
