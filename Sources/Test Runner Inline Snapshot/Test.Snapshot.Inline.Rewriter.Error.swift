#if SwiftSyntax
    public import Test

    extension Test::Test.Snapshot.Inline.Rewriter {
        @frozen public enum Error: Swift.Error {
            case readFailed(path: Swift.String, underlying: Swift.String)

            case writeFailed(path: Swift.String, underlying: Swift.String)

            case callSiteNotFound(path: Swift.String, line: Int, column: Int)
        }
    }

    extension Test::Test.Snapshot.Inline.Rewriter.Error: Swift.Equatable {}
    extension Test::Test.Snapshot.Inline.Rewriter.Error: Swift.Hashable {}
#endif
