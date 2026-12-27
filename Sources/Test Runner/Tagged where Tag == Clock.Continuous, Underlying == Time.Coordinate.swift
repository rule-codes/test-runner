import Kernel
import Tagged
import Time

extension Tagged where Tag == Clock::Clock.Continuous, Underlying == Time.Coordinate {
    func duration(to later: Self) -> Swift.Duration {
        Swift.Duration(attoseconds: later.offset.attoseconds &- offset.attoseconds)
    }
}
