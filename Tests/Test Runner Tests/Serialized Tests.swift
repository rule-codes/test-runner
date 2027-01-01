import Standard_Library_Extensions_Test_Support
import Synchronization
import Test_Runner_Test_Support
import Testing

@Suite
struct `Serialized Tests` {

    final class Order: Sendable {
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        let started = Mutex<[Int]>([])
    }

    @Test(.hang)
    @MainActor
    func `tasks enqueued during the operation run in the order they were made`() async {
        let order = Order()
        await serialized {
            var tasks: [Task<Void, Never>] = []
            tasks.reserveCapacity(200)
            for index in 0..<200 {
                tasks.append(Task.detached { order.started.withLock { $0.append(index) } })
            }
            for task in tasks { await task.value }
        }
        #expect(order.started.withLock { $0 } == Array(0..<200))
    }

    @Test
    func `a synchronous operation runs and returns`() {
        var ran = false
        serialized { ran = true }
        #expect(ran)
    }
}
