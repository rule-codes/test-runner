public import File_System

extension Test.Baseline.Storage {
    @frozen public enum Error: Swift.Error {
        case readFailed(path: File.Path, underlying: Swift.String)

        case writeFailed(path: File.Path, underlying: Swift.String)

        case directoryCreationFailed(path: File.Path, underlying: Swift.String)

        case baselineMissing(path: File.Path)
    }
}

extension Test.Baseline.Storage.Error: CustomStringConvertible {
    public var description: Swift.String {
        switch self {
        case .readFailed(let path, let underlying):
            return Self.message("Failed to read baseline at", path, underlying)

        case .writeFailed(let path, let underlying):
            return Self.message("Failed to write baseline to", path, underlying)

        case .directoryCreationFailed(let path, let underlying):
            return Self.message("Failed to create baseline directory", path, underlying)

        case .baselineMissing(let path):
            return "No baseline exists at '\(path)' and recording mode is 'never'"
        }
    }

    private static func message(_ head: Swift.String, _ path: File.Path, _ underlying: Swift.String) -> Swift.String {
        let location = path.description
        var message = ""
        message.reserveCapacity(head.utf8.count + location.utf8.count + underlying.utf8.count + 5)
        message += head
        message += " '"
        message += location
        message += "': "
        message += underlying
        return message
    }
}

extension Test.Baseline.Storage.Error: Swift.Equatable {}
extension Test.Baseline.Storage.Error: Swift.Hashable {}
