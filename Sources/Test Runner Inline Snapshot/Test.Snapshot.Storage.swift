#if SwiftSyntax
    import File_System
    import Snapshot
    import Test
    import Test_Runner_Dependency

    extension Test::Test.Snapshot.Storage {
        static func resolve<Value, Format: Sendable>(
            actual: Format,
            strategy: Snapshot.Strategy<Value, Format>,
            name: Swift.String,
            mode: Test::Test.Snapshot.Recording,
            filePath: File.Path,
            function: Swift.String,
            directory: File.Path? = nil,
            subdirectory: File.Path.Component? = nil
        ) -> Swift.String? {
            let snapshotPath = path(
                testFilePath: Swift.String(filePath),
                function: function,
                name: name,
                counter: 0,
                pathExtension: strategy.suffix ?? "",
                directory: directory,
                subdirectory: subdirectory
            )
            let actualBytes = strategy.representation.encode(actual).map(Byte.init(bitPattern:))
            let referenceBytes = reference(at: snapshotPath)
            let pathString = Swift.String("\(snapshotPath)")

            func write() -> Swift.String? {
                do throws(Self.Error) {
                    try Self.write(bytes: actualBytes, to: snapshotPath)
                    return nil
                } catch {
                    return "Failed to write snapshot: \(error)"
                }
            }

            func compare(_ reference: [Byte]) -> Swift.String? {
                if reference == actualBytes { return nil }

                guard let referenceFormat = strategy.representation.decode(reference.map(\.bitPattern)) else {
                    return "Failed to deserialize reference snapshot at: \(pathString)"
                }

                if let difference = strategy.comparison.difference(referenceFormat, actual) {
                    Test::Test.Attachment.record(
                        .init(
                            name: "actual.\(strategy.suffix ?? "bin")",
                            bytes: actualBytes
                        )
                    )
                    Test::Test.Attachment.record(
                        .init(name: "snapshot-diff.txt", string: difference.description)
                    )
                    return difference.message(
                        prefix: "Snapshot does not match reference at: \(pathString)"
                    )
                }
                return nil
            }

            switch mode {
            case .all:
                return write()

            case .missing:
                if let referenceBytes { return compare(referenceBytes) }
                return write()

            case .never:
                if let referenceBytes { return compare(referenceBytes) }
                return "No reference snapshot at: \(pathString). "
                    + "Use record mode '.missing' or '.all'."

            case .failed:
                if let referenceBytes {
                    let failure = compare(referenceBytes)
                    if failure != nil { _ = write() }
                    return failure
                }
                return write()
            }
        }
    }
#endif
