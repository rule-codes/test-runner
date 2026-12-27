import JSON

extension Test.Reporter {
    struct Envelope<Payload: JSON.Coding> {
        let fields: Fields

        init(_ payload: Payload) {
            fields = JSON.Object(
                JSON.Member("version", JSON.Number()),
                JSON.Member("id", JSON.String()),
                JSON.Member("parent_id", JSON.Optional(JSON.String())),
                JSON.Member("kind", JSON.String()),
                Record.omitted("wall_seconds", JSON.Number()),
                Record.omitted("wall_nanoseconds", JSON.Number()),
                Record.omitted("monotonic_ns", JSON.Number()),
                Record.omitted("payload", payload)
            )
        }
    }
}

extension Test.Reporter.Envelope {
    typealias Fields = JSON.Object<
        JSON.Number<Int>,
        JSON.String,
        JSON.Optional<JSON.String>,
        JSON.String,
        JSON.Optional<JSON.Number<Int>>,
        JSON.Optional<JSON.Number<Int>>,
        JSON.Optional<JSON.Number<Int>>,
        JSON.Optional<Payload>
    >

    func text(for event: Test.Event, kind: Swift.String, payload: Payload.Output?) -> Swift.String {
        Test.Reporter.Record.text(
            (
                1,
                event.identifier.description,
                event.parent?.description,
                kind,
                event.wall.map { Int($0.seconds) },
                event.wall.map { Int($0.nanoseconds) },
                event.monotonic.flatMap(Test.Reporter.Record.nanoseconds),
                payload
            ),
            by: fields
        )
    }
}
