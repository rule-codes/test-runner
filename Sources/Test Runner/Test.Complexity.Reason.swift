extension Test.Complexity {
    @frozen public enum Reason: Swift.String, Hashable, Codable {
        case insufficientData

        case insufficientScaleRange

        case nonMonotone

        case weakContinuousFit

        case noSeparatedWinner

        case inconsistentSignals
    }
}
