public import Path
public import Test
import Test_Runner_Dependency

@discardableResult
public func expect(
    _ condition: @autoclosure () -> Bool,
    _ comment: Test.Text? = nil,
    fileID: Swift.String = #fileID,
    filePath: Path = #filePath,
    line: Text.Line.Number = #line,
    column: Text.Line.Column = #column
) -> Test.Expectation {
    let holds = condition()
    let location = Source.Location(fileID: fileID, filePath: filePath, line: line, column: column)

    let expression = Test.Expression(
        id: _nextExpressionID(),
        code: "\(holds)",
        sourceLocation: location
    )

    let expectation: Test.Expectation

    if holds {
        expectation = .passing(expression)
    } else {
        let failure = Test.Expectation.Failure(
            message: "Expectation failed",
            comment: comment
        )
        expectation = .failing(expression, failure)
    }

    Test.Expectation.Collector.current?.record(expectation)
    if !expectation.isPassing {
        Test.Expectation._reportExternalFailure(
            comment.map { "Expectation failed: \($0)" } ?? "Expectation failed",
            at: location
        )
    }
    return expectation
}

@discardableResult
public func expect<T: Equatable>(
    _ lhs: T,
    equals rhs: T,
    _ comment: Test.Text? = nil,
    fileID: Swift.String = #fileID,
    filePath: Path = #filePath,
    line: Text.Line.Number = #line,
    column: Text.Line.Column = #column
) -> Test.Expectation {
    let location = Source.Location(fileID: fileID, filePath: filePath, line: line, column: column)

    let expression = Test.Expression(
        id: _nextExpressionID(),
        code: "lhs == rhs",
        sourceLocation: location,
        values: [
            .init(capturing: lhs, label: "lhs"),
            .init(capturing: rhs, label: "rhs"),
        ]
    )

    let isPassing = lhs == rhs

    let expectation: Test.Expectation

    if isPassing {
        expectation = .passing(expression)
    } else {
        let failure = Test.Expectation.Failure(
            message: "Values are not equal",
            expected: .init(capturing: rhs, label: "expected"),
            actual: .init(capturing: lhs, label: "actual"),
            comment: comment
        )
        expectation = .failing(expression, failure)
    }

    Test.Expectation.Collector.current?.record(expectation)
    if !expectation.isPassing {
        Test.Expectation._reportExternalFailure(
            comment.map { "Values are not equal: \($0)" }
                ?? "Values are not equal: expected \(rhs), got \(lhs)",
            at: location
        )
    }
    return expectation
}
