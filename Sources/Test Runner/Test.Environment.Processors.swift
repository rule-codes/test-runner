public import Cardinal

extension Test.Environment {
    @frozen public struct Processors: Hashable {
        public var physical: Cardinal

        public var logical: Cardinal

        public init(physical: Cardinal, logical: Cardinal) {
            self.physical = physical
            self.logical = logical
        }
    }
}
