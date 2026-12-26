public import Test

extension Test.Trait {
    @frozen public struct Enabled {
        public let isEnabled: Bool

        public let comment: Test.Text?

        public init(isEnabled: Bool, comment: Test.Text? = nil) {
            self.isEnabled = isEnabled
            self.comment = comment
        }
    }
}

extension Test.Trait.Enabled: Swift.Equatable {}
extension Test.Trait.Enabled: Swift.Hashable {}
