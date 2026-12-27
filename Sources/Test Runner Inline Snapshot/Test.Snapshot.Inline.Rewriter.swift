#if SwiftSyntax
    public import File_System
    import SwiftParser
    import SwiftSyntax
    import SwiftSyntaxBuilder
    public import Test

    extension Test::Test.Snapshot.Inline {
        public enum Rewriter {
        }
    }

    extension Test::Test.Snapshot.Inline.Rewriter {
        public static func write(
            from entries: [File.Path: [Test::Test.Snapshot.Inline.State.Entry]]
        ) throws(Error) {
            for (filePath, fileEntries) in entries {
                try rewriteFile(at: filePath, entries: fileEntries)
            }
        }
    }

    extension Test::Test.Snapshot.Inline.Rewriter {
        private static func rewriteFile(
            at filePath: File.Path,
            entries: [Test::Test.Snapshot.Inline.State.Entry]
        ) throws(Error) {
            let source: Swift.String
            do throws(Either<File.System.Read.Full.Error, Never>) {
                source = try File(filePath).read.full { span in
                    span.withUnsafeBufferPointer { buffer in
                        unsafe Swift.String(decoding: buffer, as: UTF8.self)
                    }
                }
            } catch {
                throw .readFailed(path: Swift.String(describing: filePath), underlying: Swift.String(describing: error))
            }

            let sourceFile = Parser.parse(source: source)
            let locationConverter = SourceLocationConverter(
                fileName: Swift.String(describing: filePath),
                tree: sourceFile
            )

            let sorted = entries.sorted { $0.line < $1.line }

            let rewriter = Syntax(
                entries: sorted,
                locationConverter: locationConverter
            )
            let rewritten = rewriter.visit(sourceFile)

            let output = rewritten.description
            do throws(File.System.Write.Atomic.Error) {
                try File(filePath).write.atomic(output)
            } catch {
                throw .writeFailed(path: Swift.String(describing: filePath), underlying: Swift.String(describing: error))
            }
        }
    }

    extension Test::Test.Snapshot.Inline.Rewriter {
        private final class Syntax: SyntaxRewriter {
            let entries: [Test::Test.Snapshot.Inline.State.Entry]
            let locationConverter: SourceLocationConverter
            private var entryIndex = 0

            init(
                entries: [Test::Test.Snapshot.Inline.State.Entry],
                locationConverter: SourceLocationConverter
            ) {
                self.entries = entries
                self.locationConverter = locationConverter
            }

            override func visit(_ node: FunctionCallExprSyntax) -> ExprSyntax {
                guard entryIndex < entries.count else {
                    return super.visit(node)
                }

                let entry = entries[entryIndex]
                let location = node.startLocation(converter: locationConverter)

                guard Text.Line.Number(exactly: location.line) == entry.line else {
                    return super.visit(node)
                }

                guard isSnapshotCall(node) else {
                    return super.visit(node)
                }

                entryIndex += 1

                let lines = locationConverter.sourceLines.prefix(Int(clamping: entry.line.underlying))
                let indent = lines.suffix(1).joined().prefix { $0 == " " || $0 == "\t" }
                let updated = applySnapshotFunction(to: node, value: entry.actual, indent: Swift.String(indent))
                return super.visit(updated)
            }

        }
    }

    private func isSnapshotCall(_ node: FunctionCallExprSyntax) -> Bool {
        node.calledExpression.trimmedDescription == "snapshot"
    }

    private func applySnapshotFunction(
        to node: FunctionCallExprSyntax,
        value: Swift.String,
        indent: Swift.String
    ) -> FunctionCallExprSyntax {
        let closure = buildSnapshotClosure(value: value, indent: indent).with(\.leadingTrivia, [])
        guard node.trailingClosure != nil else {
            return node.with(\.arguments, replacingMatches(of: node.arguments, with: closure))
        }

        let others = node.additionalTrailingClosures.filter { $0.label.text != "matches" }
        let matches = MultipleTrailingClosureElementSyntax(
            leadingTrivia: .space,
            label: .identifier("matches"),
            colon: .colonToken(trailingTrivia: .space),
            closure: closure
        )
        return node.with(\.additionalTrailingClosures, others + [matches])
    }

    private func replacingMatches(
        of arguments: LabeledExprListSyntax,
        with closure: ClosureExprSyntax
    ) -> LabeledExprListSyntax {
        let following: Swift.Set = ["fileID", "filePath", "line", "column", "function"]
        let kept = arguments.filter { $0.label?.text != "matches" }
        let before = kept.prefix { argument in !following.contains { $0 == argument.label?.text } }
        let after = kept.dropFirst(before.count)
        let old = arguments.first { $0.label?.text == "matches" }
        let matches = LabeledExprSyntax(
            leadingTrivia: old?.leadingTrivia ?? [],
            label: .identifier("matches"),
            colon: .colonToken(trailingTrivia: .space),
            expression: closure,
            trailingComma: after.isEmpty ? nil : old?.trailingComma ?? .commaToken(trailingTrivia: .space)
        )
        let separated = before.map { argument in
            argument.trailingComma == nil
                ? argument.with(\.trailingComma, .commaToken(trailingTrivia: .space))
                : argument
        }
        return LabeledExprListSyntax(separated + [matches] + after)
    }

    private func buildSnapshotClosure(
        value: Swift.String,
        indent: Swift.String
    ) -> ClosureExprSyntax {
        let innerIndent = indent + "    "

        let hashString = hashes(for: value)

        let closureBody: Swift.String
        if value.isEmpty {
            closureBody = """
                \(hashString)\"\"\"
                \(innerIndent)\"\"\"\(hashString)
                """
        } else {
            let indentedValue =
                value
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { line in
                    line.isEmpty ? Swift.String(line) : "\(innerIndent)\(line)"
                }
                .joined(separator: "\n")

            closureBody = """
                \(hashString)\"\"\"
                \(indentedValue)
                \(innerIndent)\"\"\"\(hashString)
                """
        }

        return ClosureExprSyntax(
            leadingTrivia: .space,
            leftBrace: .leftBraceToken(),
            statements: Parser.parse(source: closureBody).statements
                .with(\.leadingTrivia, .newline + .spaces(innerIndent.count)),
            rightBrace: .rightBraceToken(
                leadingTrivia: .newline + .spaces(indent.count)
            )
        )
    }

    func hashes(for value: Swift.String) -> Swift.String {
        var hashes = ""
        while value.utf8.contains("\\\(hashes)".utf8) || value.utf8.contains("\"\"\"\(hashes)".utf8) {
            hashes += "#"
        }
        return hashes
    }
#endif
