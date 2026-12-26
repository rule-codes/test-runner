extension Test.Environment {
    @frozen public struct Version: Hashable {
        public var system: Swift.String

        public var swift: Swift.String

        public init(
            system: Swift.String,
            swift: Swift.String
        ) {
            self.system = system
            self.swift = swift
        }
    }
}
