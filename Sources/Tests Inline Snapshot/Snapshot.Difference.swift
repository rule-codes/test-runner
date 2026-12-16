#if SwiftSyntax
    import Snapshot
    import Test

    extension Snapshot.Difference {
        func message(prefix: Swift.String) -> Swift.String {
            var result = prefix + "\n" + summary
            guard !lines.isEmpty else { return result }

            var expected: [Swift.String] = []
            var actual: [Swift.String] = []
            for line in lines {
                switch line {
                case .context(let value):
                    expected.append(value)
                    actual.append(value)

                case .removed(let value):
                    expected.append(value)

                case .added(let value):
                    actual.append(value)
                }
            }
            result += "\n\n\(Test::Test.Snapshot.Diff.styled(expected, actual))"
            return result
        }
    }
#endif
