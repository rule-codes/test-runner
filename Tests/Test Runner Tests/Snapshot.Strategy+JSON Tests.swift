import File_System
import JSON
import JSON_Schema
import Snapshot
import Standard_Library_Extensions_Test_Support
import Test_Runner_Test_Support
import Testing

enum `Snapshot.Strategy+JSON Tests` {}

extension `Snapshot.Strategy+JSON Tests` {
    struct Point: JSON.Coded, Sendable {
        let x: Int
        let y: Int

        static var coder: Coder { Coder() }

        struct Coder: JSON.Coding, Sendable {
            typealias Input = JSON.Span.Stream
            typealias Output = Point
            typealias Failure = JSON.Error

            let object = JSON.Object(
                JSON.Member("x", JSON.Number<Int>()),
                JSON.Member("y", JSON.Number<Int>())
            )

            var shape: JSON.Shape { object.shape }

            func parse(_ input: inout JSON.Span.Stream) throws(JSON.Error) -> Point {
                let (x, y) = try object.parse(&input)
                return Point(x: x, y: y)
            }

            func serialize(_ output: Point, into buffer: inout Self.Buffer) throws(JSON.Error) {
                try object.serialize((output.x, output.y), into: &buffer)
            }
        }
    }

    @Suite(.hang)
    struct Test {
        static let value = JSON.object([("b", .number(2)), ("a", .number(1))])
    }
}

extension `Snapshot.Strategy+JSON Tests`.Test {
    @Test(arguments: [false, true])
    func `a JSON value is captured with sorted keys and compared as its strategy says`(structural: Bool) async throws {
        let strategy: Snapshot.Strategy<JSON, Swift.String> = structural ? .structural : .json

        let text = try await strategy.capture(Self.value)

        #expect(strategy.suffix == "json")
        #expect(text.firstRange(of: "\"a\"")!.lowerBound < text.firstRange(of: "\"b\"")!.lowerBound)
        #expect((strategy.comparison.difference(#"{"a":1,"b":2}"#, text) == nil) == structural)
    }

    @Test
    func `a coded value is captured as its JSON`() async throws {
        let strategy: Snapshot.Strategy<`Snapshot.Strategy+JSON Tests`.Point, Swift.String> = .json

        let text = try await strategy.capture(.init(x: 1, y: 2))

        #expect(strategy.suffix == "json")
        #expect(text.contains("\"x\"") && text.contains("\"y\""))
    }
}

extension `Snapshot.Strategy+JSON Tests`.Test {
    @Test(arguments: [false, true])
    func `a value that has no JSON gives an error and not a crash`(structural: Bool) async throws {
        let strategy: Snapshot.Strategy<Double, Swift.String> = structural ? .structural : .json

        await #expect(throws: Snapshot.Error.self) { try await strategy.capture(.nan) }
        #expect(try await strategy.capture(1.5) == "1.5")
    }

    @Test
    func `a layout and an order of keys are used as given`() async throws {
        let value = JSON.object([("b", .number(2)), ("a", .number(1))])

        #expect(try await Snapshot.Strategy<JSON, Swift.String>.json(layout: .compacted, keys: .preserved).capture(value) == #"{"b":2,"a":1}"#)
        #expect(try await Snapshot.Strategy<JSON, Swift.String>.structural(layout: .compacted, keys: .sorted).capture(value) == #"{"a":1,"b":2}"#)
    }
}
