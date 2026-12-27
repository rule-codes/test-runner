import Environment
public import File_System
import JSON
public import Thread

extension Test.History {
    public enum Storage {}
}

extension Test.History.Storage {
    public static func path(
        root: File.Path,
        testID: Test.ID,
        fingerprint: Swift.String
    ) -> File.Path {
        testID.directory(in: root) / File.Path.Component(escaping: "\(fingerprint).jsonl")
    }

}

extension Test.History.Storage {
    public static var isEnabled: Bool {
        guard let value = Environment.read("SWIFT_BENCHMARK_HISTORY") else {
            return true
        }
        return value.lowercased() != "false"
    }

    public static var maxRecords: Int? {
        guard let value = Environment.read("SWIFT_BENCHMARK_HISTORY_MAX"),
            let max = Int(value), max > 0
        else { return nil }
        return max
    }
}

extension Test.History.Storage {
    public static func append(
        _ record: Test.History.Record,
        root: File.Path
    ) throws(Error) {
        let filePath = path(
            root: root,
            testID: record.test,
            fingerprint: record.environment.fingerprint
        )

        if let parent = filePath.parent {
            try _ensureDirectory(at: parent)
        }

        let line: Swift.String
        do throws(JSON.Error) {
            line = try record.text() + "\n"
        } catch {
            throw .writeFailed(path: filePath, underlying: Swift.String(describing: error))
        }

        do throws(File.System.Write.Append.Error) {
            try File(filePath).write.append(line)
        } catch {
            throw .writeFailed(
                path: filePath,
                underlying: Swift.String(describing: error)
            )
        }

        if let max = maxRecords {
            _pruneIfNeeded(at: filePath, maximum: max)
        }
    }

    private static func _ensureDirectory(
        at path: File.Path
    ) throws(Error) {
        let dir = File.Directory(path)
        if dir.stat.exists { return }

        do throws(File.System.Create.Directory.Error) {
            try dir.create.recursive()
        } catch {
            throw .directoryCreationFailed(
                path: path,
                underlying: Swift.String(describing: error)
            )
        }
    }

    private static func _pruneIfNeeded(at path: File.Path, maximum: Int) {
        let lines = _records(at: path) { (time: $1.timestamp, text: Swift.String($0)) }
        guard lines.count > maximum else { return }

        let kept = lines.sorted { $0.time < $1.time }.suffix(maximum)
        let content = kept.map(\.text).joined(separator: "\n") + "\n"
        do throws(File.System.Write.Atomic.Error) {
            try File(path).write.atomic(content)
        } catch {
        }
    }
}

extension Test.History.Storage {
    public static func append(
        _ record: Test.History.Record,
        root: File.Path
    ) async throws(Either<Thread.Pool.Error, Test.History.Storage.Error>) {
        let record = record
        let root = root
        try await Thread.Pool.shared.run { () throws(Error) in
            try append(record, root: root)
        }
    }
}

extension Test.History.Storage {
    public static func load(at path: File.Path) -> [Test.History.Record] {
        _records(at: path) { $1 }
    }

    private static func _records<Kept>(
        at path: File.Path,
        keeping keep: (Substring, Test.History.Record) -> Kept
    ) -> [Kept] {
        let file = File(path)
        guard file.stat.exists else { return [] }

        do throws(Either<File.System.Read.Full.Error, Never>) {
            return try file.read.full { span in
                let content = span.withUnsafeBufferPointer {
                    unsafe Swift.String(decoding: $0, as: UTF8.self)
                }
                return _parseJSONL(content, keeping: keep)
            }
        } catch {
            return []
        }
    }

    public static func load(
        root: File.Path,
        testID: Test.ID,
        fingerprint: Swift.String
    ) -> [Test.History.Record] {
        load(at: path(root: root, testID: testID, fingerprint: fingerprint))
    }

    private static func _parseJSONL<Kept>(
        _ content: Swift.String,
        keeping keep: (Substring, Test.History.Record) -> Kept
    ) -> [Kept] {
        var records: [Kept] = []
        for line in content.split(separator: "\n", omittingEmptySubsequences: true) {
            let record: Test.History.Record
            do throws(JSON.Error) {
                record = try Test.History.Record.coder.parse(Swift.String(line))
            } catch {
                continue
            }
            records.append(keep(line, record))
        }
        return records
    }
}

extension Test.History.Storage {
    public static func load(
        root: File.Path,
        testID: Test.ID,
        fingerprint: Swift.String
    ) async throws(Thread.Pool.Error) -> [Test.History.Record] {
        let filePath = path(root: root, testID: testID, fingerprint: fingerprint)
        let run:
            (
                Swift.Duration?, sending @escaping () -> [Test.History.Record]
            ) async throws(Thread.Pool.Error) -> sending [Test.History.Record] = Thread
                .Pool.shared.run
        return try await run(nil) {
            load(at: filePath)
        }
    }
}
