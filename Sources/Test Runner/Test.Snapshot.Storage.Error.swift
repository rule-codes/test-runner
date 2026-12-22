public import File_System
public import Test

extension Test.Snapshot.Storage {
    @frozen public enum Error: Swift.Error, Sendable {
        case readFailed(path: File.Path, underlying: Swift.String)

        case writeFailed(path: File.Path, underlying: Swift.String)

        case directoryCreationFailed(path: File.Path, underlying: Swift.String)
    }
}

extension Test.Snapshot.Storage.Error: CustomStringConvertible {
    public var description: Swift.String {
        switch self {
        case .readFailed(let path, let underlying):
            return "Failed to read snapshot at '\(path)': \(underlying)"

        case .writeFailed(let path, let underlying):
            return "Failed to write snapshot to '\(path)': \(underlying)"

        case .directoryCreationFailed(let path, let underlying):
            return "Failed to create snapshot directory '\(path)': \(underlying)"
        }
    }
}
