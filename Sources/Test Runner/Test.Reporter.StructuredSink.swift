import File_System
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
    fileprivate actor StructuredSink: Sink.Implementation {
        private var destination: Destination

        init(path: Path::Path) {
            self.destination = Destination(path: path)
        }
    }
}

extension Test.Reporter.StructuredSink {
    func send(_ event: Test.Event) async {
        let file = event.attachment.flatMap { destination.write($0, of: event) }
        guard let record = Self.record(for: event, attachmentFile: file) else { return }
        destination.write(record + "\n")
    }

    func finish() async {}

    private static func record(for event: Test.Event, attachmentFile: File.Path.Component?) -> Swift.String? {
        let testID = event.id?.fullyQualifiedName
        switch event.kind {
        case .attachmentRecorded:
            guard let attachment = event.attachment else { return nil }
            return Test.Reporter.Envelope(Test.Reporter.Payload.attachment).text(
                for: event,
                kind: "attachmentRecorded",
                payload: (testID, attachment.name, attachment.contentType.map { "\($0)" }, attachmentFile.map(\.string))
            )

        case .run.started:
            return Test.Reporter.Envelope(JSON.coder).text(for: event, kind: "runStarted", payload: nil)

        case .test.started:
            return Test.Reporter.Envelope(Test.Reporter.Payload.started).text(for: event, kind: "testStarted", payload: testID)

        case .test.ended:
            return Test.Reporter.Envelope(Test.Reporter.Payload.ended).text(
                for: event,
                kind: "testEnded",
                payload: (testID, event.result.map { "\($0)" }, event.elapsed?.in.seconds)
            )

        case .test.skipped:
            return Test.Reporter.Envelope(Test.Reporter.Payload.skipped).text(
                for: event,
                kind: "testSkipped",
                payload: (testID, event.reason?.plain)
            )

        case .expectationChecked:
            guard let expectation = event.expectation, expectation.isFailing else { return nil }
            return Test.Reporter.Envelope(Test.Reporter.Payload.expectation).text(
                for: event,
                kind: "expectationFailed",
                payload: (
                    testID,
                    expectation.expression.code,
                    location(expectation.expression.sourceLocation),
                    expectation.failure?.message.plain,
                    expectation.failure?.expected?.string,
                    expectation.failure?.actual?.string
                )
            )

        case .issueRecorded:
            guard let issue = event.issue else { return nil }
            return Test.Reporter.Envelope(Test.Reporter.Payload.issue).text(
                for: event,
                kind: "issueRecorded",
                payload: (testID, "\(issue.kind)", issue.sourceLocation.map(location))
            )

        case .run.ended:
            return Test.Reporter.Envelope(Test.Reporter.Payload.run).text(
                for: event,
                kind: "runEnded",
                payload: event.elapsed?.in.seconds
            )

        default:
            guard let payload = event.payload else { return nil }
            return Test.Reporter.Envelope(JSON.coder).text(for: event, kind: event.kind.underlying, payload: json(payload))
        }
    }

    private static func json(_ payload: Swift.String) -> JSON? {
        do throws(JSON.Error) {
            let value = try JSON.parse(payload)
            return value.isNull ? JSON?.none : value
        } catch {
            return .string(payload)
        }
    }

    private static func location(_ location: Source.Location) -> (Swift.String, UInt, UInt) {
        (location.file.id, location.line.underlying, UInt(location.column.underlying))
    }
}
