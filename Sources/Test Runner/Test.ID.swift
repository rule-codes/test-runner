import File_System

extension Test.ID {
    func directory(in root: File.Path) -> File.Path {
        var result = root / File.Path.Component(escaping: module)
        for part in (suite ?? "").split(separator: ".") {
            // swiftlint:disable:next shorthand_operator
            result = result / File.Path.Component(escaping: Swift.String(part))
        }
        return result / File.Path.Component(escaping: name)
    }
}
