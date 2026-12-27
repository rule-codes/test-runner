import Console
import Formatter
import Time

extension Test.Diagnostic {
    public static func summary(_ diagnostics: [Test.Diagnostic]) {
        guard !diagnostics.isEmpty else { return }

        let sorted = diagnostics.sorted { $0.name.qualified < $1.name.qualified }
        let format = Formatter::Formatter.Duration(
            numeric: Formatter::Formatter.Number(fractionDigits: 3)
        )

        let displayNames = _stripCommonPrefix(sorted.map(\.name.qualified))
        let nameWidth = displayNames.lazy.map { $0.columns() }.reduce(4) { Swift.max($0, $1) }

        print("\n\(Test.Rendering.styled("PERFORMANCE SUMMARY", .bold))\n")
        let title = "Test".padded(columns: nameWidth)
        print("| \(title) |     Median |        Min |")
        print("|-\(Swift.String(title.map { _ in "-" }))-|------------|------------|")

        for (diagnostic, displayName) in zip(sorted, displayNames) {
            let median = _right(diagnostic.measurement.median.formatted(format), width: 10)
            let min = _right(diagnostic.measurement.min.formatted(format), width: 10)
            print("| \(displayName.padded(columns: nameWidth)) | \(median) | \(min) |")
        }

        print("")
    }

    private static func _right(_ s: Swift.String, width: Int) -> Swift.String {
        Swift.String(repeating: " ", count: Swift.max(0, width - s.count)) + s
    }

    private static func _stripCommonPrefix(_ names: [Swift.String]) -> [Swift.String] {
        guard let first = names.first else { return names }
        let shared = names.reduce(first[...]) { shared, name in
            shared.prefix(zip(shared, name).prefix { $0 == $1 }.count)
        }
        let length = shared.reversed().drop { $0 != "." }.count
        return names.map { Swift.String($0.dropFirst(length)) }
    }
}
