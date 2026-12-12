import JSON

extension JSON.Coded {
    func text() throws(JSON.Error) -> Swift.String {
        var bytes: [UInt8] = []
        try Self.coder.serialize(self, into: &bytes)
        return Swift.String(decoding: bytes, as: UTF8.self)
    }

    func value() throws(JSON.Error) -> JSON {
        try JSON.parse(text())
    }
}
