import JSON
public import Path
import Test

extension Test.Reporter {
    public static func json(to path: Path::Path? = nil) -> Test.Reporter {
        Test.Reporter {
            Sink(JSONSink(outputPath: path))
        }
    }
}

extension Test.Reporter {
    private actor JSONSink: Sink.Implementation {
        private var destination: Destination
        private var count = 0

        init(outputPath: Path::Path?) {
            self.destination = Destination(path: outputPath)
        }

        func send(_ event: Test.Event) async {
            let record = Test.Reporter.jsonRecord(for: event).serialize()
            destination.write(count == 0 ? "{\"events\":[\n\(record)" : ",\n\(record)")
            count += 1
        }

        func finish() async {
            destination.write(count == 0 ? "{\"events\":[]}\n" : "\n]}\n")
        }
    }
}

extension Test.Reporter {
    static func jsonRecord(for event: Test.Event) -> JSON {
        var fields: [(Swift.String, JSON)] = [
            ("id", .string(event.identifier.description)),
            ("parent_id", event.parent.map { .string($0.description) } ?? .null),
            ("kind", .string(event.kind.underlying)),
        ]

        if let id = event.id {
            fields.append(("test_id", .string(id.fullyQualifiedName)))
        }

        if let result = event.result {
            fields.append(("result", .string("\(result)")))
        }

        if let wall = event.wall {
            fields.append(("wall_seconds", .number(Swift.Int(wall.seconds))))
            fields.append(("wall_nanoseconds", .number(Swift.Int(wall.nanoseconds))))
        }

        if let monotonic = event.monotonic {
            fields.append(("monotonic_ns", .number(nanoseconds(monotonic))))
        }

        if let duration = event.elapsed {
            fields.append(("elapsed_ns", .number(nanoseconds(duration))))
        }

        return .object(fields)
    }

    static func nanoseconds(_ duration: Swift.Duration) -> Swift.Int {
        let components = duration.components
        return Swift.Int(components.seconds) * 1_000_000_000
            + Swift.Int(components.attoseconds / 1_000_000_000)
    }
}
