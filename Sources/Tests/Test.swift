public import Ownership

extension Test {
    public typealias Box<T: Sendable> = Ownership.Box<T>
}

extension Test {
    // SAFETY: the C signature of swift-testing's test content record accessor, which the @Test macro's expansion emits and the runtime's discovery calls; its layout is fixed by that ABI.
    @unsafe public typealias __TestContentRecordAccessor =
        @convention(c) (
            _ outValue: UnsafeMutableRawPointer,
            _ type: UnsafeRawPointer,
            _ hint: UnsafeRawPointer?,
            _ reserved: UInt
        ) -> CBool

    public typealias __TestContentRecord = (
        kind: UInt32,
        reserved1: UInt32,
        accessor: __TestContentRecordAccessor?,
        context: UInt,
        reserved2: UInt
    )
}
