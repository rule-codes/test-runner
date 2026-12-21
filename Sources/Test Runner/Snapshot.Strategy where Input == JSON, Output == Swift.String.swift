public import JSON
public import Snapshot

extension Snapshot.Strategy where Input == JSON, Output == Swift.String {
    public static var json: Self {
        json()
    }

    public static func json(layout: JSON.Layout = .indented, keys: JSON.Order = .sorted) -> Self {
        Self(
            suffix: "json",
            representation: .text,
            comparison: .lines,
            capture: { (json: JSON) -> Swift.String in
                json.serialize(layout: layout, keys: keys)
            }
        )
    }
}

extension Snapshot.Strategy where Input == JSON, Output == Swift.String {
    public static var structural: Self {
        structural()
    }

    public static func structural(
        layout: JSON.Layout = .indented,
        keys: JSON.Order = .sorted
    ) -> Self {
        Self(
            suffix: "json",
            representation: .text,
            comparison: .json,
            capture: { (json: JSON) -> Swift.String in
                json.serialize(layout: layout, keys: keys)
            }
        )
    }
}
