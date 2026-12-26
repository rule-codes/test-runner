extension Test.Trait {
    @frozen public struct Exclusive {
        public let group: Swift.String

        public init(group: Swift.String) {
            self.group = group
        }
    }
}

extension Test.Trait.Exclusive {
    public static let globalGroup = "__global__"
}

extension Test.Trait.Exclusive: Swift.Equatable {}
extension Test.Trait.Exclusive: Swift.Hashable {}
