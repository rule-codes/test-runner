import JSON
public import Path
import Test

extension Test.Reporter {
    public static func structured(to path: Path::Path) -> Test.Reporter {
        Test.Reporter {
            Sink(StructuredSink(path: path))
        }
    }
}

extension Test.Reporter {
    private actor StructuredSink: Sink.Implementation {
        private var destination: Destination

        init(path: Path::Path) {
            self.destination = Destination(path: path)
        }

        func send(_ event: Test.Event) async {
            let file = event.attachment.flatMap { destination.write($0, of: event) }
            guard let record = Self.record(for: event, attachmentFile: file) else { return }
            destination.write(record.serialize() + "\n")
        }

        func finish() async {}

        private static func record(for event: Test.Event, attachmentFile: Swift.String? = nil) -> JSON? {
            switch event.kind {
            case .attachmentRecorded:
                guard let attachment = event.attachment else { return nil }
                return envelope(
                    event,
                    "attachmentRecorded",
                    payload: .object(
                        testFields(event) + Test.Reporter.attachmentFields(attachment, file: attachmentFile)
                    )
                )

            case .run.started:
                return envelope(event, "runStarted")

            case .test.started:
                return envelope(
                    event,
                    "testStarted",
                    payload: .object(
                        testFields(event)
                    )
                )

            case .test.ended:
                var fields = testFields(event)
                if let result = event.result {
                    fields.append(("result", .string("\(result)")))
                }
                if let elapsed = event.elapsed {
                    fields.append(("elapsed_seconds", .number(elapsed.in.seconds)))
                }
                return envelope(event, "testEnded", payload: .object(fields))

            case .test.skipped:
                var fields = testFields(event)
                if let reason = event.reason {
                    fields.append(("reason", .string(reason.plain)))
                }
                return envelope(event, "testSkipped", payload: .object(fields))

            case .expectationChecked:
                guard let expectation = event.expectation, expectation.isFailing else {
                    return nil
                }
                var fields = testFields(event)
                fields.append(("expression", .string(expectation.expression.code)))
                let loc = expectation.expression.sourceLocation
                fields.append(
                    (
                        "source_location",
                        .object([
                            ("fileID", .string(loc.file.id)),
                            ("line", .number(Swift.Int(loc.line.underlying))),
                            ("column", .number(Swift.Int(loc.column.underlying.rawValue))),
                        ])
                    )
                )
                if let failure = expectation.failure {
                    fields.append(("message", .string(failure.message.plain)))
                    if let expected = failure.expected {
                        fields.append(("expected", .string(expected.string)))
                    }
                    if let actual = failure.actual {
                        fields.append(("actual", .string(actual.string)))
                    }
                }
                return envelope(event, "expectationFailed", payload: .object(fields))

            case .issueRecorded:
                guard let issue = event.issue else { return nil }
                var fields = testFields(event)
                fields.append(("issue_kind", .string("\(issue.kind)")))
                if let loc = issue.sourceLocation {
                    fields.append(
                        (
                            "source_location",
                            .object([
                                ("fileID", .string(loc.file.id)),
                                ("line", .number(Swift.Int(loc.line.underlying))),
                                ("column", .number(Swift.Int(loc.column.underlying.rawValue))),
                            ])
                        )
                    )
                }
                return envelope(event, "issueRecorded", payload: .object(fields))

            case .run.ended:
                var fields: [(Swift.String, JSON)] = []
                if let elapsed = event.elapsed {
                    fields.append(("elapsed_seconds", .number(elapsed.in.seconds)))
                }
                return envelope(event, "runEnded", payload: .object(fields))

            default:
                if let payload = event.payload {
                    let parsed: JSON
                    do throws(JSON.Error) {
                        parsed = try JSON.parse(payload)
                    } catch {
                        parsed = .string(payload)
                    }
                    return envelope(event, event.kind.underlying, payload: parsed)
                }
                return nil
            }
        }

        private static func envelope(_ event: Test.Event, _ kind: Swift.String, payload: JSON = .null) -> JSON {
            var fields: [(Swift.String, JSON)] = [
                ("version", .number(1)),
                ("id", .string(event.identifier.description)),
                ("parent_id", event.parent.map { .string($0.description) } ?? .null),
                ("kind", .string(kind)),
            ]
            if let wall = event.wall {
                fields.append(("wall_seconds", .number(Swift.Int(wall.seconds))))
                fields.append(("wall_nanoseconds", .number(Swift.Int(wall.nanoseconds))))
            }
            if let monotonic = event.monotonic {
                fields.append(("monotonic_ns", .number(Test.Reporter.nanoseconds(monotonic))))
            }
            if !payload.isNull {
                fields.append(("payload", payload))
            }
            return .object(fields)
        }

        private static func testFields(_ event: Test.Event) -> [(Swift.String, JSON)] {
            var fields: [(Swift.String, JSON)] = []
            if let id = event.id {
                fields.append(("test_id", .string(id.fullyQualifiedName)))
            }
            return fields
        }
    }
}
