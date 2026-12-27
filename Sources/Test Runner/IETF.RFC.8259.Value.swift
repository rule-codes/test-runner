import JSON

extension IETF.RFC.`8259`.Value {
    var redactable: Swift.String {
        switch self {
        case .string(let text): text
        case .number(let number): "\(number)"
        case .bool(let flag): "\(flag)"
        case .null: "null"
        case .array, .object: "\(self)"
        }
    }

    func replacing(
        at path: ArraySlice<Swift.String>,
        with replacement: (Self) -> Self
    ) -> Self {
        guard let segment = path.first else { return replacement(self) }
        return replacing(child: segment) { $0.replacing(at: path.dropFirst(), with: replacement) }
    }

    func replacing(
        matching pattern: ArraySlice<Swift.String>,
        with replacement: Self
    ) -> Self {
        guard let segment = pattern.first else { return replacement }
        let remaining = pattern.dropFirst()
        switch segment {
        case "**":
            return replacing(matching: remaining, with: replacement)
                .replacingChildren { $0.replacing(matching: pattern, with: replacement) }

        case "*":
            return replacingChildren { $0.replacing(matching: remaining, with: replacement) }

        default:
            return replacing(child: segment) { $0.replacing(matching: remaining, with: replacement) }
        }
    }

    private func replacing(child segment: Swift.String, _ transform: (Self) -> Self) -> Self {
        switch self {
        case .object(var members):
            guard let child = members[segment] else { return self }
            members[segment] = transform(child)
            return .object(members)

        case .array(let elements):
            guard let position = Int(segment) else { return self }
            return .array(
                IETF.RFC.`8259`.Array(
                    elements.enumerated().map { index, element in index == position ? transform(element) : element }
                )
            )

        case .null, .bool, .number, .string:
            return self
        }
    }

    private func replacingChildren(_ transform: (Self) -> Self) -> Self {
        switch self {
        case .object(let members):
            .object(IETF.RFC.`8259`.Object(members.map { (key: $0.key, value: transform($0.value)) }))

        case .array(let elements):
            .array(IETF.RFC.`8259`.Array(elements.map(transform)))

        case .null, .bool, .number, .string:
            self
        }
    }
}
