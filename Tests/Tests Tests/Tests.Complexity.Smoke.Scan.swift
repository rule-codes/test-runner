extension `Tests.Complexity Tests`.Smoke {
    final class Scan {
        private let values: [Int]
        private var sink = 0

        init(count: Int) {
            values = Array(0..<count)
        }

        @inline(never)
        func callAsFunction(_ count: Int) {
            var sum = 0
            for value in values.prefix(count) {
                sum &+= value
            }
            sink = sum
        }

        func report() {
            print("Linear scan sum: \(sink)")
        }
    }
}
