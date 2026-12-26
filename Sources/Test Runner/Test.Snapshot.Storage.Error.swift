public import File_System
public import Test

extension Test.Snapshot.Storage {
    @frozen public enum Error: Swift.Error {
        case readFailed(path: File.Path, underlying: Swift.String)

        case writeFailed(path: File.Path, underlying: Swift.String)

        case directoryCreationFailed(path: File.Path, underlying: Swift.String)
    }
}

extension Test.Snapshot.Storage.Error: CustomStringConvertible {
    public var description: Swift.String {
        switch self {
        case .readFailed(let path, let underlying):
            return Self.message("Failed to read snapshot at", path, underlying)

        case .writeFailed(let path, let underlying):
            return Self.message("Failed to write snapshot to", path, underlying)

        case .directoryCreationFailed(let path, let underlying):
            return Self.message("Failed to create snapshot directory", path, underlying)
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

extension Test.Snapshot.Storage.Error: Swift.Equatable {}
extension Test.Snapshot.Storage.Error: Swift.Hashable {}
