extension Test.Trait {
    @frozen public struct Exclusive: Sendable {
        public let group: Swift.String

        public init(group: Swift.String) {
            self.group = group
        }
    }
}

extension Test.Trait.Exclusive {
    public static let globalGroup = "__global__"
}
