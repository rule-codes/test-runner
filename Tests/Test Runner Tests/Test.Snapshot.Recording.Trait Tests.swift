import Standard_Library_Extensions_Test_Support
import Test_Runner_Apple_Testing_Bridge
import Test_Runner_Dependency
import Test_Runner_Test_Support
import Testing

extension Test::Test.Snapshot.Recording {
    @Suite(.hang, .snapshots(record: .never))
    struct `Trait Tests` {
        @Test
        func `a suite's recording trait reaches its tests`() {
            #expect(Test::Test.Snapshot.Configuration.current?.recording == .never)
        }
    }
}

extension Test::Test.Snapshot.Recording {
    @Suite(.hang)
    struct `Trait Scope Tests` {}
}

extension Test::Test.Snapshot.Recording.`Trait Scope Tests` {
    @Test
    func `the trait applies to nested suites and runs the test once under its mode`() async throws {
        let trait = Test::Test.Snapshot.Recording.Trait.snapshots(record: .all)
        #expect(trait.isRecursive)

        try await confirmation { ran in
            try await trait.provideScope(for: #require(Testing.Test.current), testCase: nil) {
                #expect(Test::Test.Snapshot.Configuration.current?.recording == .all)
                ran()
            }
        }
    }
}
