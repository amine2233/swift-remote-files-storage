import Foundation
import Path

extension AbsolutePath {
    /// Init `AbsoluthePath` to transform argument from string into `AbsoluthePath`
    ///
    /// This init is used to extend `ExpressibleByArgument`
    ///
    /// - Parameter argument: The argument come form command
    init?(argument: String) {
        let url: AbsolutePath? = if argument.isEmpty {
            .currentWorkingDirectory
        } else if argument == "." {
            .currentWorkingDirectory
        } else if argument.hasPrefix("./") {
            .currentWorkingDirectory.appending(component: argument.deletingPrefix("./"))
        } else if !argument.hasPrefix("/") {
            .currentWorkingDirectory.appending(component: argument)
        } else {
            try? AbsolutePath(validating: argument)
        }
        guard let url else { return nil }

        self = url
    }
}

extension String {
    func deletingPrefix(_ prefix: String) -> String {
        guard hasPrefix(prefix) else { return self }

        return String(dropFirst(prefix.count))
    }
}

extension AbsolutePath {
    /// The path url
    var path: URL {
        URL(fileURLWithPath: pathString)
    }
}

extension AbsolutePath {
    /// The current working directory of the file system.
    ///
    /// Retrieves the absolute path of the current working directory.
    /// - Throws: A runtime error if the current directory path cannot be validated.
    static var currentWorkingDirectory: AbsolutePath {
        try! AbsolutePath(validating: FileManager.default.currentDirectoryPath)
    }

    /// The temporary working directory.
    static var temporary: AbsolutePath {
        try! AbsolutePath(validating: NSTemporaryDirectory())
    }

    /// A Boolean value indicating whether the path represents the current working directory.
    var isCurrentWorkingDirectory: Bool {
        self == .currentWorkingDirectory
    }

    /// A Boolean value indicating whether the path is an empty string.
    var isEmpty: Bool {
        pathString.isEmpty
    }

    /// Returns true if the path represents an actual filesystem entry that is *not* a directory.
    var isFile: Bool {
        var isDir: ObjCBool = true
        return FileManager.default.fileExists(atPath: pathString, isDirectory: &isDir) && !isDir.boolValue
    }
}
