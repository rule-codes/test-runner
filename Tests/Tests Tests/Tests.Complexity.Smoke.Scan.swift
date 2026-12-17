import Cardinal

extension `Tests.Complexity Tests`.Smoke {
    final class Scan {
        private let values: [Int]
        private var sink = 0

        init(count: Int) {
            values = Array(0..<count)
        }

        @inline(never)
        func callAsFunction(_ count: Int) -> Cardinal {
            var sum = 0
            var read: UInt = 0
            for value in values.prefix(count) {
                sum &+= value
                read += 1
            }
            sink = sum
            return Cardinal(read)
        }

        func report() {
            print("Linear scan sum: \(sink)")
        }
    }
}
