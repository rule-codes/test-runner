import File_System
import JSON

extension Test.Reporter {
    enum Record {}
}

extension Test.Reporter.Record {
    static let coder = JSON.Object(
        JSON.Member("id", JSON.String()),
        JSON.Member("parent_id", JSON.Optional(JSON.String())),
        JSON.Member("kind", JSON.String()),
        omitted("test_id", JSON.String()),
        omitted("result", result),
        omitted("wall_seconds", JSON.Number<Int>()),
        omitted("wall_nanoseconds", JSON.Number<Int>()),
        omitted("monotonic_ns", JSON.Number<Int>()),
        omitted("elapsed_ns", JSON.Number<Int>()),
        omitted("attachment_name", JSON.String()),
        omitted("attachment_type", JSON.String()),
        omitted("attachment_file", JSON.String())
    )

    static let result = JSON.Choice(["passed", "failed", "skipped"])

    static func omitted<Value: JSON.Coding>(
        _ key: Swift.String,
        _ value: Value
    ) -> JSON.Member<JSON.Optional<Value>> {
        JSON.Member(key, JSON.Optional(value, nulls: .omitted), absent: .some(nil))
    }
}

extension Test.Reporter.Record {
    static func text(for event: Test.Event, attachmentFile: File.Path.Component? = nil) -> Swift.String {
        text(
            (
                event.identifier.description,
                event.parent?.description,
                event.kind.underlying,
                event.id?.fullyQualifiedName,
                event.result.map { "\($0)" },
                event.wall.map { Int($0.seconds) },
                event.wall.map { Int($0.nanoseconds) },
                event.monotonic.map(nanoseconds),
                event.elapsed.map(nanoseconds),
                event.attachment?.name,
                event.attachment?.contentType.map { "\($0)" },
                attachmentFile.map(\.string)
            ),
            by: coder
        )
    }

    static func text<Coder: JSON.Coding>(_ output: Coder.Output, by coder: Coder) -> Swift.String {
        do throws(JSON.Error) {
            var bytes: [UInt8] = []
            try coder.serialize(output, into: &bytes)
            return Swift.String(decoding: bytes, as: UTF8.self)
        } catch {
            preconditionFailure("a report record holds a value that JSON cannot write: \(error)")
        }
    }

    static func nanoseconds(_ duration: Swift.Duration) -> Int {
        let components = duration.components
        return Int(components.seconds) * 1_000_000_000 + Int(components.attoseconds / 1_000_000_000)
    }
}
