import JSON

extension Test.Reporter {
    enum Payload {}
}

extension Test.Reporter.Payload {
    static let started = JSON.Object(testID)

    static let ended = JSON.Object(
        testID,
        Test.Reporter.Record.omitted("result", Test.Reporter.Record.result),
        elapsed
    )

    static let skipped = JSON.Object(
        testID,
        Test.Reporter.Record.omitted("reason", JSON.String())
    )

    static let expectation = JSON.Object(
        testID,
        JSON.Member("expression", JSON.String()),
        JSON.Member("source_location", location),
        Test.Reporter.Record.omitted("message", JSON.String()),
        Test.Reporter.Record.omitted("expected", JSON.String()),
        Test.Reporter.Record.omitted("actual", JSON.String())
    )

    static let issue = JSON.Object(
        testID,
        JSON.Member("issue_kind", JSON.String()),
        Test.Reporter.Record.omitted("source_location", location)
    )

    static let attachment = JSON.Object(
        testID,
        JSON.Member("attachment_name", JSON.String()),
        Test.Reporter.Record.omitted("attachment_type", JSON.String()),
        Test.Reporter.Record.omitted("attachment_file", JSON.String())
    )

    static let run = JSON.Object(elapsed)
}

extension Test.Reporter.Payload {
    private static let testID = Test.Reporter.Record.omitted("test_id", JSON.String())

    private static let elapsed = Test.Reporter.Record.omitted("elapsed_seconds", JSON.Number<Double>())

    private static let location = JSON.Object(
        JSON.Member("fileID", JSON.String()),
        JSON.Member("line", JSON.Number<UInt>()),
        JSON.Member("column", JSON.Number<UInt>())
    )
}
