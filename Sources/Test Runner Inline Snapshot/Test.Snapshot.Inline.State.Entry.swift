#if SwiftSyntax
    public import File_System
    public import Test
    import Product_Macro

    extension Test::Test.Snapshot.Inline.State {
        @Memberwise
        @frozen public struct Entry: Sendable {
            public let expected: Swift.String?

            public let actual: Swift.String

            public let wasRecording: Bool

            public let filePath: File.Path

            public let function: Swift.String

            public let line: Text.Line.Number

            public let column: Text.Line.Column
        }
    }
#endif
