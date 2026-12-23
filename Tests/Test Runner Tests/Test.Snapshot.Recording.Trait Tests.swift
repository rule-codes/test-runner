import Test_Runner_Apple_Testing_Bridge
import Test_Runner_Dependency
import Test_Runner_Test_Support
import Testing

extension Test::Test.Snapshot.Recording {
    @Suite(.timeLimit(.minutes(1)), .snapshots(record: .never))
    struct `Trait Tests` {
        @Test
        func `a suite's recording trait reaches its tests`() {
            #expect(Test::Test.Snapshot.Configuration.current?.recording == .never)
        }
    }
}
