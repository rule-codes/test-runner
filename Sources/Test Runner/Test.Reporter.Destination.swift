import File_System
public import Path
import Test

extension Test.Reporter {
    struct Destination: Sendable {
        let path: Path::Path?
        private var started = false
        private var failed = false

        init(path: Path::Path?) {
            self.path = path
        }
    }
}

extension Test.Reporter.Destination {
    mutating func write(_ text: Swift.String) {
        guard let path else {
            print(text, terminator: "")
            return
        }
        let file = File(path)
        if started {
            do throws(File.System.Write.Append.Error) {
                try file.write.append(text)
            } catch {
                report(error, path: path)
            }
        } else {
            do throws(File.System.Write.Atomic.Error) {
                try file.write.atomic(text)
                started = true
            } catch {
                report(error, path: path)
            }
        }
    }
}

extension Test.Reporter.Destination {
    mutating func write(_ attachment: Test.Attachment, of event: Test.Event) -> File.Path.Component? {
        guard let path, let directory = path.parent else { return nil }
        let name = File.Path.Component(unchecked: Self.fileName(for: attachment, of: event))
        let file = directory / name
        do throws(File.System.Write.Atomic.Error) {
            try File(file).write.atomic(contentsOf: attachment.bytes)
            return name
        } catch {
            report(error, path: file)
            return nil
        }
    }

    private static func fileName(for attachment: Test.Attachment, of event: Test.Event) -> Swift.String {
        let identifier = event.identifier.description
        guard let dot = attachment.name.lastIndex(of: "."), dot != attachment.name.startIndex else {
            return identifier
        }
        let suffix = attachment.name[dot...]
        guard suffix.count > 1, !suffix.contains("/") else { return identifier }
        return identifier + suffix
    }
}

extension Test.Reporter.Destination {
    private mutating func report(_ error: some Swift.Error, path: Path::Path) {
        guard !failed else { return }
        failed = true
        print("warning: the test reporter could not write to \(path.string): \(error)")
    }
}
