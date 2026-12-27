import JSON
public import Snapshot

extension Snapshot.Redaction where Value == Swift.String {
    public static func json(
        path jsonPath: Swift.String,
        replacement: Swift.String
    ) -> Self {
        let segments = jsonPath.split(separator: ".").map(Swift.String.init)
        return Self { text in
            redacted(text) { $0.replacing(at: segments[...]) { _ in .string(replacement) } }
        }
    }

    public static func json(
        path jsonPath: Swift.String,
        replacement: @escaping @Sendable (Swift.String) -> Swift.String
    ) -> Self {
        let segments = jsonPath.split(separator: ".").map(Swift.String.init)
        return Self { text in
            redacted(text) { $0.replacing(at: segments[...]) { .string(replacement($0.redactable)) } }
        }
    }

    public static func json(
        glob pattern: Swift.String,
        replacement: Swift.String
    ) -> Self {
        let segments = pattern.split(separator: ".").map(Swift.String.init)
        return Self { text in
            redacted(text) { $0.replacing(matching: segments[...], with: .string(replacement)) }
        }
    }
}

extension Snapshot.Redaction where Value == Swift.String {
    private static func redacted(
        _ text: Swift.String,
        _ transform: (IETF.RFC.`8259`.Value) -> IETF.RFC.`8259`.Value
    ) -> Swift.String {
        do throws(IETF.RFC.`8259`.Error) {
            return JSON(transform(try JSON.Decode.parse(text))).serialize(layout: .indented, keys: .sorted)
        } catch {
            return text
        }
    }
}
