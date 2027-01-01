import Environment
import Standard_Library_Extensions_Test_Support
import Test_Runner_Test_Support
import Testing

enum `Test.Baseline.Recording Tests` {}

extension `Test.Baseline.Recording Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
    }
}

extension `Test.Baseline.Recording Tests`.Test.Unit {
    @Test
    func `raw values match expected strings`() {
        #expect(Test::Test.Baseline.Recording.normal.rawValue == "normal")
        #expect(Test::Test.Baseline.Recording.all.rawValue == "all")
        #expect(Test::Test.Baseline.Recording.never.rawValue == "never")
    }

    @Test
    func `current defaults to normal`() {
        let mode = Test::Test.Baseline.Recording.current
        #expect(mode == .normal)
    }
}

extension `Test.Baseline.Recording Tests`.Test.Unit {
    @Test(.hang)
    func `the environment chooses the mode in any case of letters`() async {
        await #expect(processExitsWith: .success) {
            for (value, mode) in [("ALL", .all), ("never", .never), ("other", .normal)] as [(Swift.String, Test::Test.Baseline.Recording)] {
                try Environment.write("SWIFT_BENCHMARK_RECORD", to: value)
                precondition(Test::Test.Baseline.Recording.current == mode, value)
            }
        }
    }
}
