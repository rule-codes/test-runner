import File_System
import IETF_RFC_3986

extension File.Path.Component {
    init(escaping text: Swift.String) {
        if !text.utf8.contains(0x25), text != ".", text != ".." {
            do throws(File.Path.Component.Error) {
                try self.init(text)
                return
            } catch {}
        }
        let escaped = IETF.RFC.`3986`.percentEncode(text.utf8, allowing: Self.plain)
        self.init(unchecked: "%" + Swift.String(decoding: escaped, as: UTF8.self))
    }

    private static let plain = IETF.RFC.`3986`.ByteSet.unreserved.subtracting(IETF.RFC.`3986`.ByteSet(ascii: "."))
}
