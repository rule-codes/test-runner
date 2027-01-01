import JSON

extension JSON.Coded {
    func text() throws(JSON.Error) -> Swift.String {
        let bytes: [Byte] = try Self.coder.serialize(self)
        return Swift.String(decoding: bytes, as: UTF8.self)
    }

    func value() throws(JSON.Error) -> JSON {
        try JSON.parse(text())
    }
}
