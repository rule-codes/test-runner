extension Test.Diagnostic {
    public actor Collector {
        private var diagnostics: [Test.Diagnostic] = []

        public init() {}
    }
}

extension Test.Diagnostic.Collector {
    public static let shared = Test.Diagnostic.Collector()

    public func append(_ diagnostic: Test.Diagnostic) {
        diagnostics.append(diagnostic)
    }

    public func drain() -> [Test.Diagnostic] {
        defer { diagnostics.removeAll() }
        return diagnostics
    }

    public var isEmpty: Bool {
        diagnostics.isEmpty
    }
}
