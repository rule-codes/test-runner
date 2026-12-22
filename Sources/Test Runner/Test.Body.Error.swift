extension Test.Body {
    @frozen public enum Error: Swift.Error, Sendable {
        case caught(type: Swift.String, description: Swift.String)

        case requirementFailed
    }
}
