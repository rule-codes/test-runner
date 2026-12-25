#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Test
    import Test_Runner_Apple_Testing_Bridge
    import Testing

    extension Allocations {
        private static let trait: Test::Test.Snapshot.Recording.Trait = .snapshots(record: .never)

        @Test
        func `Testing.Trait.snapshots(record:) by hand`() {
            Self.record("Testing.Trait.snapshots(record:)", expected: 0) {
                let trait: Test::Test.Snapshot.Recording.Trait = .snapshots(record: .never)
                Benchmark.consume(trait)
            }
        }

        @Test
        func `Test.Snapshot.Recording.Trait.isRecursive by hand`() {
            Self.record("Test::Test.Snapshot.Recording.Trait.isRecursive", expected: 0) { Benchmark.consume(Self.trait.isRecursive) }
        }

        @Test
        func `Test.Snapshot.Recording.Trait.provideScope by hand`() {
            let test = Testing.Test.current!
            Self.record("Test::Test.Snapshot.Recording.Trait.provideScope(for:testCase:performing:)", expected: 5) {
                do { try await Self.trait.provideScope(for: test, testCase: nil, performing: {}) } catch {}
            }
        }

        @Test
        func `Test.Trait.Collection.Modifier.provideScope by hand`() {
            let test = Testing.Test.current!
            Self.record("Test::Test.Trait.Collection.Modifier.provideScope(for:testCase:performing:)", expected: 0) {
                do { try await Test::Test.Trait.Collection.Modifier.serialized.provideScope(for: test, testCase: nil, performing: {}) } catch {}
            }
        }
    }
#endif
