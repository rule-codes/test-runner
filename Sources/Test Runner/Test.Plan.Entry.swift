public import Test

extension Test.Plan {
    @frozen public struct Entry {
        public let id: Test.ID

        public let modifiers: [Test.Trait.Collection.Modifier]

        public let body: Test.Body

        public init(
            id: Test.ID,
            modifiers: [Test.Trait.Collection.Modifier] = [],
            body: Test.Body
        ) {
            self.id = id
            self.modifiers = modifiers
            self.body = body
        }
    }
}
