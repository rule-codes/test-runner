extension Tests.Diagnostic {
    public actor Collector {
        private var diagnostics: [Tests.Diagnostic] = []

        public init() {}
    }
}

extension Tests.Diagnostic.Collector {
    public static let shared = Tests.Diagnostic.Collector()

    public func append(_ diagnostic: Tests.Diagnostic) {
        diagnostics.append(diagnostic)
    }

    public func drain() -> [Tests.Diagnostic] {
        defer { diagnostics.removeAll() }
        return diagnostics
    }

    public var isEmpty: Bool {
        diagnostics.isEmpty
    }
}
