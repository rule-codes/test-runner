public import File_System
import JSON
public import Thread

extension Test.Complexity.Baseline {

    public static func path(
        root: File.Path? = nil,
        key: Swift.String
    ) -> File.Path {
        let baseRoot = root ?? Test.Baseline.Storage.root()
        return baseRoot / "complexity" / File.Path.Component(unchecked: "\(key).json")
    }

    public static func load(at path: File.Path) -> Test.Complexity.Baseline? {
        let file = File(path)
        guard file.stat.exists else { return nil }

        do {
            return try file.read.full { span in
                let bytes: [Byte] = span.withUnsafeBufferPointer { unsafe .init($0) }
                return try Test.Complexity.Baseline.coder.parse(bytes.span)
            }
        } catch {
            return nil
        }
    }

    public func save(
        to path: File.Path
    ) throws(Test.Baseline.Storage.Error) {
        if let parent = path.parent {
            let dir = File.Directory(parent)
            if !dir.stat.exists {
                do throws(File.System.Create.Directory.Error) {
                    try dir.create.recursive()
                } catch {
                    throw Test.Baseline.Storage.Error.directoryCreationFailed(
                        path: parent,
                        underlying: Swift.String(describing: error)
                    )
                }
            }
        }

        let content: Swift.String
        do throws(JSON.Error) {
            content = try value().serialize(layout: .indented)
        } catch {
            throw Test.Baseline.Storage.Error.writeFailed(path: path, underlying: Swift.String(describing: error))
        }
        do throws(File.System.Write.Atomic.Error) {
            try File(path).write.atomic(content)
        } catch {
            throw Test.Baseline.Storage.Error.writeFailed(
                path: path,
                underlying: Swift.String(describing: error)
            )
        }
    }

}

extension Test.Complexity.Baseline {
    public static func load(
        at path: File.Path
    ) async throws(Thread.Pool.Error) -> Test.Complexity.Baseline? {
        let path = path
        let run:
            (
                Swift.Duration?, sending @escaping () -> Test.Complexity.Baseline?
            ) async throws(Thread.Pool.Error) -> sending Test.Complexity.Baseline? = Thread
                .Pool.shared.run
        return try await run(nil) {
            load(at: path)
        }
    }

    public func save(
        to path: File.Path
    ) async throws(Either<Thread.Pool.Error, Test.Baseline.Storage.Error>) {
        let baseline = self
        let path = path
        try await Thread.Pool.shared.run { () throws(Test.Baseline.Storage.Error) in
            try baseline.save(to: path)
        }
    }
}
