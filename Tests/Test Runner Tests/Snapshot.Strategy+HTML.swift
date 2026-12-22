import Test_Runner_Test_Support
import Testing
import WHATWG_HTML_Render

extension Snapshot.Strategy
where Input: WHATWG.HTML.Document.`Protocol`, Output == Swift.String {
    static var html: Self {
        .html()
    }

    static func html(configuration: WHATWG.HTML.Render.Configuration = .pretty) -> Self {
        Self(
            suffix: "html",
            representation: .text,
            comparison: .lines,
            capture: { (value: Input) -> Swift.String in
                WHATWG.HTML.Render.Configuration.$current.withValue(configuration) {
                    do throws(WHATWG.HTML.Render.Configuration.Error) {
                        return try Swift.String(value, configuration: configuration)
                    } catch {
                        Issue.record("HTML rendering failed: \(error)")
                        return "HTML rendering failed: \(error)"
                    }
                }
            }
        )
    }
}

extension Snapshot.Strategy where Input: WHATWG.HTML.View, Output == Swift.String {
    static var html: Self {
        .html()
    }

    static func html(configuration: WHATWG.HTML.Render.Configuration = .pretty) -> Self {
        Self(
            suffix: "html",
            representation: .text,
            comparison: .lines,
            capture: { (value: Input) -> Swift.String in
                WHATWG.HTML.Render.Configuration.$current.withValue(configuration) {
                    do throws(WHATWG.HTML.Render.Configuration.Error) {
                        return try Swift.String(value, configuration: configuration)
                    } catch {
                        Issue.record("HTML rendering failed: \(error)")
                        return "HTML rendering failed: \(error)"
                    }
                }
            }
        )
    }
}
