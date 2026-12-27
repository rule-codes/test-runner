#if SwiftSyntax
    import File_System
    import Snapshot
    public import Test

    extension Test::Test.Snapshot.Inline {
        public static let state = State()
    }

    extension Test::Test.Snapshot.Inline {
        // swiftlint:disable function_parameter_count
        static func resolve<Value>(
            actual: Swift.String,
            strategy: Snapshot.Strategy<Value, Swift.String>,
            expected: (() -> Swift.String)?,
            mode: Test::Test.Snapshot.Recording,
            filePath: File.Path,
            line: Text.Line.Number,
            column: Text.Line.Column,
            function: Swift.String
        ) -> Swift.String? {
            let expectedValue = expected?()

            func register() {
                state.register(
                    .init(
                        expected: expectedValue,
                        actual: actual,
                        wasRecording: true,
                        filePath: filePath,
                        function: function,
                        line: line,
                        column: column
                    )
                )
            }

            if mode == .all {
                register()
                return nil
            }
            guard let expectedValue else {
                if mode == .never {
                    return "No inline snapshot found. Run with record mode '.missing' or '.all'."
                }
                register()
                return nil
            }
            guard let difference = strategy.comparison.difference(expectedValue, actual) else { return nil }
            if mode == .failed {
                register()
                return difference.message(prefix: "Inline snapshot mismatch. Updated recorded. Re-run to assert.")
            }
            return difference.message(prefix: "Inline snapshot does not match.")
        }
        // swiftlint:enable function_parameter_count
    }
#endif
