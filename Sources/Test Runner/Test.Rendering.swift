import Console
import Formatter
import JSON
import Test

extension Test {
    enum Rendering {}
}

extension Test.Rendering {
    static func number(_ value: Double, digits: Cardinal) -> Swift.String {
        value.formatted(Formatter::Formatter.Number(fractionDigits: digits))
    }

    static func duration(_ value: Swift.Duration, digits: Cardinal? = nil) -> Swift.String {
        value.formatted(Formatter::Formatter.Duration(numeric: Formatter::Formatter.Number(fractionDigits: digits)))
    }

    static func styled(_ text: Swift.String, _ style: Console.Style) -> Swift.String {
        style.apply(to: text, capability: Test.consoleCapability)
    }
}

extension Test.Rendering {
    static func json(_ value: Double, digits: Cardinal) -> Swift.String {
        value.isFinite ? number(value, digits: digits) : "null"
    }

    static func json(_ text: Swift.String) -> Swift.String {
        JSON.string(text).serialize()
    }
}
