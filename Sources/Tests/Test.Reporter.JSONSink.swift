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

        if let duration = event.elapsed {
            let components = duration.components
            let nanoseconds =
                Swift.Int(components.seconds) * 1_000_000_000
                + Swift.Int(components.attoseconds / 1_000_000_000)
            fields.append(("elapsed_ns", .number(nanoseconds)))
        }

        return .object(fields)
    }
}
