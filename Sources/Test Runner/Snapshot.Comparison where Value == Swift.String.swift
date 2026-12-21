import JSON
public import Snapshot
internal import Tree_Keyed

extension Snapshot.Comparison where Value == Swift.String {
    public static var json: Self {
        Self { old, new in
            let oldValue: IETF.RFC.`8259`.Value
            let newValue: IETF.RFC.`8259`.Value
            do throws(IETF.RFC.`8259`.Error) {
                oldValue = try JSON.Decode.parse(old)
                newValue = try JSON.Decode.parse(new)
            } catch {
                return Self.lines.difference(old, new)
            }

            let oldTree: __Tree<__TreeColumn.Keyed<IETF.RFC.`8259`.Value, Swift.String>>
            let newTree: __Tree<__TreeColumn.Keyed<IETF.RFC.`8259`.Value, Swift.String>>
            do throws(__Tree<__TreeColumn.Keyed<IETF.RFC.`8259`.Value, Swift.String>>.Error) {
                oldTree = try _jsonToKeyedTree(oldValue)
                newTree = try _jsonToKeyedTree(newValue)
            } catch {
                return Self.lines.difference(old, new)
            }
            let treeDiff = __Tree<__TreeColumn.Keyed<IETF.RFC.`8259`.Value, Swift.String>>.diff(
                from: oldTree,
                to: newTree
            )

            guard !treeDiff.isEmpty else { return nil }

            let changes: [Snapshot.Difference.Change] =
                treeDiff.operations.compactMap { op in
                    switch op {
                    case .added(let path, let value):
                        guard !_jsonIsContainer(value) else { return nil }
                        return .added(
                            path: path,
                            value: _jsonDisplayValue(value)
                        )

                    case .removed(let path, let value):
                        guard !_jsonIsContainer(value) else { return nil }
                        return .removed(
                            path: path,
                            value: _jsonDisplayValue(value)
                        )

                    case .modified(let path, let old, let new):
                        return .modified(
                            path: path,
                            old: _jsonDisplayValue(old),
                            new: _jsonDisplayValue(new)
                        )
                    }
                }

            let lines: [Swift.String] = changes.map { change in
                switch change {
                case .added(let path, let value):
                    "+ \(_jsonFormatPath(path)): \(value)"

                case .removed(let path, let value):
                    "- \(_jsonFormatPath(path)): \(value)"

                case .modified(let path, let old, let new):
                    "~ \(_jsonFormatPath(path)): \(old) → \(new)"
                }
            }

            let count = changes.count
            let noun = count == 1 ? "change" : "changes"
            let summary = "\(count) structural \(noun):\n" + lines.joined(separator: "\n")

            return Snapshot.Difference(
                summary: summary,
                changes: changes
            )
        }
    }
}
