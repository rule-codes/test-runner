public import Test

extension Test.Trait {
    @frozen public struct Bug {
        public let id: Swift.String

        public let comment: Test.Text?

        public init(id: Swift.String, comment: Test.Text? = nil) {
            self.id = id
            self.comment = comment
        }
    }
}

extension Test.Trait.Bug: Swift.Equatable {}
extension Test.Trait.Bug: Swift.Hashable {}
