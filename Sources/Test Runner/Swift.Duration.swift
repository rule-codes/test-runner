import JSON
import Time

extension Swift.Duration {
    init(measured seconds: Double) throws(JSON.Error) {
        guard seconds.magnitude < 9_000_000_000 else {
            throw .typeMismatch(expected: "a duration below 9000000000 seconds", got: "\(seconds)")
        }
        self = .seconds(seconds)
    }
}
