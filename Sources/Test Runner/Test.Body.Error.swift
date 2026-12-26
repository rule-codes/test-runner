extension Test.Body {
    @frozen public enum Error: Swift.Error {
        case caught(type: Swift.String, description: Swift.String)

        case requirementFailed
    }
}

extension Test.Body.Error: Swift.Equatable {}
extension Test.Body.Error: Swift.Hashable {}
