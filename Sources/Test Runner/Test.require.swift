public import Path
public import Test
import Test_Runner_Dependency

public func require(
    _ condition: @autoclosure () -> Bool,
    _ comment: Test.Text? = nil,
    fileID: Swift.String = #fileID,
    filePath: Path = #filePath,
    line: Int = #line,
    column: Int = #column
) throws(Test.Requirement.Failed) {
    let holds = condition()
    let collector = Test.Expectation.Collector.current

    guard !holds || collector != nil else { return }

    let location = Source.Location(fileID: fileID, filePath: filePath, line: Text.Line.Number(UInt(line)), column: Text.Line.Column(_unchecked: Cardinal(UInt(column))))

    let expression = Test.Expression(
        id: _nextExpressionID(),
        code: "\(holds)",
        sourceLocation: location
    )
    let expectationID = _nextExpectationID()

    guard holds else {
        let failure = Test.Expectation.Failure(
            message: "Requirement failed",
            comment: comment
        )
        let expectation = Test.Expectation(
            id: expectationID,
            expression: expression,
            isPassing: false,
            failure: failure
        )
        collector?.record(expectation)
        Test.Expectation._reportExternalFailure(
            comment.map { "Requirement failed: \($0)" } ?? "Requirement failed",
            at: location
        )
        throw Test.Requirement.Failed(
            message: comment ?? "Requirement failed",
            sourceLocation: location
        )
    }
    let expectation = Test.Expectation(
        id: expectationID,
        expression: expression,
        isPassing: true
    )
    collector?.record(expectation)
}

public func require<T>(
    _ optional: T?,
    _ comment: Test.Text? = nil,
    fileID: Swift.String = #fileID,
    filePath: Path = #filePath,
    line: Int = #line,
    column: Int = #column
) throws(Test.Requirement.Failed) -> T {
    let collector = Test.Expectation.Collector.current

    if let value = optional, collector == nil { return value }

    let location = Source.Location(fileID: fileID, filePath: filePath, line: Text.Line.Number(UInt(line)), column: Text.Line.Column(_unchecked: Cardinal(UInt(column))))

    let expression = Test.Expression(
        id: _nextExpressionID(),
        code: "require(\(T.self)?)",
        sourceLocation: location
    )
    let expectationID = _nextExpectationID()

    guard let value = optional else {
        let failure = Test.Expectation.Failure(
            message: "Required value was nil",
            comment: comment
        )
        let expectation = Test.Expectation(
            id: expectationID,
            expression: expression,
            isPassing: false,
            failure: failure
        )
        collector?.record(expectation)
        Test.Expectation._reportExternalFailure(
            comment.map { "Required value was nil: \($0)" } ?? "Required value was nil",
            at: location
        )
        throw Test.Requirement.Failed(
            message: comment ?? "Required value was nil",
            sourceLocation: location
        )
    }

    let expectation = Test.Expectation(
        id: expectationID,
        expression: expression,
        isPassing: true
    )
    collector?.record(expectation)
    return value
}

public func require<T: Equatable>(
    _ lhs: T,
    equals rhs: T,
    _ comment: Test.Text? = nil,
    fileID: Swift.String = #fileID,
    filePath: Path = #filePath,
    line: Int = #line,
    column: Int = #column
) throws(Test.Requirement.Failed) {
    let location = Source.Location(fileID: fileID, filePath: filePath, line: Text.Line.Number(UInt(line)), column: Text.Line.Column(_unchecked: Cardinal(UInt(column))))
    let collector = Test.Expectation.Collector.current
    let holds = lhs == rhs

    guard !holds || collector != nil else { return }

    let expression = Test.Expression(
        id: _nextExpressionID(),
        code: "lhs == rhs",
        sourceLocation: location,
        values: [
            .init(capturing: lhs, label: "lhs"),
            .init(capturing: rhs, label: "rhs"),
        ]
    )
    let expectationID = _nextExpectationID()

    guard holds else {
        let message =
            comment
            ?? Test.Text([
                .init("Expected ", style: .plain),
                .init(String(describing: rhs), style: .value),
                .init(" but got ", style: .plain),
                .init(String(describing: lhs), style: .value),
            ])

        let failure = Test.Expectation.Failure(
            message: "Values are not equal",
            expected: .init(capturing: rhs, label: "expected"),
            actual: .init(capturing: lhs, label: "actual"),
            comment: comment
        )
        let expectation = Test.Expectation(
            id: expectationID,
            expression: expression,
            isPassing: false,
            failure: failure
        )
        collector?.record(expectation)
        Test.Expectation._reportExternalFailure(
            comment.map { "Values are not equal: \($0)" }
                ?? "Values are not equal: expected \(rhs), got \(lhs)",
            at: location
        )
        throw Test.Requirement.Failed(
            message: message,
            sourceLocation: location
        )
    }
    let expectation = Test.Expectation(
        id: expectationID,
        expression: expression,
        isPassing: true
    )
    collector?.record(expectation)
}
