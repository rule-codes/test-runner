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

            switch mode {
            case .all:
                register()
                return nil

            case .missing where expectedValue == nil:
                register()
                return nil

            case .missing, .never:
                guard let expectedValue else {
                    return mode == .never
                        ? "No inline snapshot found. Run with record mode '.missing' or '.all'."
                        : nil
                }
                if let difference = strategy.comparison.difference(expectedValue, actual) {
                    return difference.message(prefix: "Inline snapshot does not match.")
                }
                return nil

            case .failed:
                guard let expectedValue else {
                    register()
                    return nil
                }
                if let difference = strategy.comparison.difference(expectedValue, actual) {
                    register()
                    return difference.message(
                        prefix: "Inline snapshot mismatch. Updated recorded. Re-run to assert."
                    )
                }
                return nil
            }
        }
        // swiftlint:enable function_parameter_count
    }
#endif
