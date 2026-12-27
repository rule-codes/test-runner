import File_System
public import Git

extension Test {
    @frozen public struct Git {
        public let sha: Git::Git.Object.ID?

        public let branch: Git::Git.Ref.Name?
    }
}

extension Test.Git {
    static let branches = "refs/heads/"

    public static func capture() -> Self {
        guard let head = _read(".git/HEAD") else {
            return Self(sha: nil, branch: nil)
        }

        let refPrefix = "ref: "
        if head.hasPrefix(refPrefix) {
            let ref = Swift.String(head.dropFirst(refPrefix.count))
            let sha = File.Path(checking: ".git/\(ref)").flatMap(_read)
            let branch = ref.hasPrefix(Self.branches) ? Git::Git.Ref.Name(rawValue: ref) : nil
            return Self(sha: sha.flatMap(Git::Git.Object.ID.init(rawValue:)), branch: branch)
        }

        return Self(sha: Git::Git.Object.ID(rawValue: head), branch: nil)
    }
}

private func _read(_ path: File.Path) -> Swift.String? {
    let file = File(path)
    guard file.stat.exists else { return nil }
    let result: Swift.String
    do throws(Either<File.System.Read.Full.Error, Never>) {
        result = try file.read.full { span in
            span.withUnsafeBufferPointer { buffer in
                unsafe Swift.String(decoding: buffer, as: UTF8.self)
            }
        }
    } catch {
        return nil
    }

    var trimmed = Substring(result)
    while trimmed.last?.isWhitespace == true { _ = trimmed.popLast() }
    return trimmed.isEmpty ? nil : Swift.String(trimmed)
}

extension Test.Git: Swift.Equatable {}
extension Test.Git: Swift.Hashable {}
