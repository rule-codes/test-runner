import Kernel
import Test
import Time

#if os(Windows)
    import Microsoft_Windows_32_Kernel_Time
#else
    import ISO_9945_Kernel_Time
#endif

extension Test.Event {
    static func realtime() -> Time::Time.Instant {
        #if os(Windows)
            Microsoft.Windows32.Kernel.Time.realtime()
        #else
            Time::Time.Instant.realtime()
        #endif
    }

    static func stamped(
        id: Test.ID? = nil,
        identifier: Identifier = .random(),
        parent: Identifier? = nil,
        kind: Kind,
        elapsed: Swift.Duration? = nil,
        result: Result? = nil,
        case: Test.Case? = nil,
        reason: Test.Text? = nil,
        expectation: Test.Expectation? = nil,
        issue: Test.Issue? = nil,
        payload: Swift.String? = nil,
        attachment: Test.Attachment? = nil
    ) -> Test.Event {
        Test.Event(
            id: id,
            identifier: identifier,
            parent: parent,
            kind: kind,
            wall: realtime(),
            monotonic: Clock::Clock.Continuous.now.offset,
            elapsed: elapsed,
            result: result,
            case: `case`,
            reason: reason,
            expectation: expectation,
            issue: issue,
            payload: payload,
            attachment: attachment
        )
    }
}
