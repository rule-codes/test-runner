public import Path
import Test

extension Test.Reporter {
    public static func json(to path: Path::Path? = nil) -> Test.Reporter {
        Test.Reporter {
            Sink(JSONSink(outputPath: path))
        }
    }
}

extension Test.Reporter {
    fileprivate actor JSONSink: Sink.Implementation {
        private var destination: Destination
        private var count = 0

        init(outputPath: Path::Path?) {
            self.destination = Destination(path: outputPath)
        }
    }
}

extension Test.Reporter.JSONSink {
    func send(_ event: Test.Event) async {
        let file = event.attachment.flatMap { destination.write($0, of: event) }
        let record = Test.Reporter.Record.text(for: event, attachmentFile: file)
        destination.write(count == 0 ? "{\"events\":[\n\(record)" : ",\n\(record)")
        count += 1
    }

    func finish() async {
        destination.write(count == 0 ? "{\"events\":[]}\n" : "\n]}\n")
    }
}
