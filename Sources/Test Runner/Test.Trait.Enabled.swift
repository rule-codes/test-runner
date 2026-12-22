public import Test

extension Test.Trait {
    @frozen public struct Enabled: Sendable {
        public let isEnabled: Bool

        public let comment: Test.Text?

        public init(isEnabled: Bool, comment: Test.Text? = nil) {
            self.isEnabled = isEnabled
            self.comment = comment
        }
    }
}
