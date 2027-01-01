import Environment
import Standard_Library_Extensions_Test_Support
import Test_Runner_Dependency
import Test_Runner_Test_Support
import Testing

extension Test::Test.Snapshot.Configuration {
    @Suite
    struct `Configuration Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Snapshot.Configuration.`Configuration Tests`.Unit {
    @Test
    func `default uses missing recording mode`() {
        let config = Test::Test.Snapshot.Configuration.default
        #expect(config.recording == .missing)
    }

    @Test
    func `init stores custom values`() {
        let config = Test::Test.Snapshot.Configuration(recording: .all)
        #expect(config.recording == .all)
    }

    @Test
    func `resolve returns explicit when provided`() {
        let result = Test::Test.Snapshot.Configuration.resolve(recording: .all)
        #expect(result == .all)
    }

    @Test
    func `resolve returns missing as default fallback`() {
        let result = Test::Test.Snapshot.Configuration.resolve(recording: nil)
        #expect(result == .missing)
    }
}

extension Test::Test.Snapshot.Configuration.`Configuration Tests`.`Edge Case` {
    @Test
    func `snapshotDirectory defaults to nil`() {
        let config = Test::Test.Snapshot.Configuration.default
        #expect(config.directory == nil)
    }
}

extension Test::Test.Snapshot.Configuration.`Configuration Tests`.`Edge Case` {
    @Test(.hang)
    func `the configuration of a scope wins over the environment, which wins over the default`() async {
        await #expect(processExitsWith: .success) {
            try Environment.write("SWIFT_SNAPSHOT_RECORD", to: "never")
            precondition(Test::Test.Snapshot.Configuration.resolve(recording: nil) == .never)
            await Test::Test.Snapshot.with(.init(recording: .all)) {
                precondition(Test::Test.Snapshot.Configuration.resolve(recording: nil) == .all)
                precondition(Test::Test.Snapshot.Configuration.resolve(recording: .failed) == .failed)
            }
            try Environment.write("SWIFT_SNAPSHOT_RECORD", to: "other")
            precondition(Test::Test.Snapshot.Configuration.resolve(recording: nil) == .missing)
        }
    }
}
