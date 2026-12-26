public import File_System

extension Test.History.Storage {
    @frozen public enum Error: Swift.Error {
        case writeFailed(path: File.Path, underlying: Swift.String)

        case directoryCreationFailed(path: File.Path, underlying: Swift.String)
    }
}

extension Test.History.Storage.Error: Swift.Equatable {}
extension Test.History.Storage.Error: Swift.Hashable {}
