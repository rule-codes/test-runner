import Cardinal
import Standard_Library_Extensions_Test_Support
import Test_Runner
import Testing

extension `Test.Complexity Tests` {
    @Suite(.serialized)
    struct Smoke {
        @Suite(.serialized) struct Performance {}
    }
}

extension `Test.Complexity Tests`.Smoke.Performance {

    @Test
    func `array sort is no worse than quadratic`() {
        let diagnostic = Test::Test.Complexity.analyze(
            sizes: [
                500, 1_000, 2_000, 5_000, 10_000,
                20_000, 50_000, 100_000, 200_000, 500_000,
            ],
            diagnostic: .unprinted,
            cost: { n in
                var array = (0..<n).map { ($0 &* 2_654_435_761) % n }
                var comparisons: UInt = 0
                array.sort {
                    comparisons += 1
                    return $0 < $1
                }
                return Cardinal(comparisons)
            }
        )

        let result = diagnostic.result
        #expect(result.confidence != .inconclusive)
        #expect(result.isNoWorseThan(.quadratic))
        #expect(result.evidence.exponent.value > 0.8)
        #expect(result.evidence.exponent.value < 2.5)
    }

    @Test
    func `linear scan is no worse than quadratic`() {
        let scan = `Test.Complexity Tests`.Smoke.Scan(count: 30_000_000)
        defer { scan.report() }

        let diagnostic = Test::Test.Complexity.analyze(
            sizes: [
                1_000, 3_000, 10_000, 30_000, 100_000,
                300_000, 1_000_000, 3_000_000, 10_000_000, 30_000_000,
            ],
            diagnostic: .printed,
            cost: { n in scan(n) }
        )

        let result = diagnostic.result
        #expect(result.confidence != .inconclusive)
        #expect(result.isNoWorseThan(.quadratic))
        #expect(result.evidence.exponent.value > 0.5)
        #expect(result.evidence.exponent.value < 1.5)
    }

    @Test(.hang)
    func `async linear scan is no worse than quadratic`() async {
        let scan = `Test.Complexity Tests`.Smoke.Scan(count: 30_000_000)
        defer { scan.report() }

        let diagnostic = await Test::Test.Complexity.analyze(
            sizes: [
                1_000, 3_000, 10_000, 30_000, 100_000,
                300_000, 1_000_000, 3_000_000, 10_000_000, 30_000_000,
            ],
            diagnostic: .printed,
            cost: { (n: Int) async in scan(n) }
        )

        let result = diagnostic.result
        #expect(result.confidence != .inconclusive)
        #expect(result.isNoWorseThan(.quadratic))
        #expect(result.evidence.exponent.value > 0.5)
        #expect(result.evidence.exponent.value < 1.5)
    }

    @Test
    func `matrix product is refused as no worse than quadratic`() {
        let diagnostic = Test::Test.Complexity.analyze(
            sizes: [2, 4, 8, 16, 32, 64, 128, 256],
            diagnostic: .unprinted,
            cost: { n in
                var multiplications: UInt = 0
                for _ in 0..<n {
                    for _ in 0..<n {
                        for _ in 0..<n {
                            multiplications += 1
                        }
                    }
                }
                return Cardinal(multiplications)
            }
        )

        let result = diagnostic.result
        #expect(result.best?.complexity == .cubic)
        #expect(!result.isNoWorseThan(.quadratic))
    }
}
