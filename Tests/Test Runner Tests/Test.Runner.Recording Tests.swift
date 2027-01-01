import File_System
import Standard_Library_Extensions_Test_Support
import Test_Runner_Dependency
import Test_Runner_Test_Support
import Testing

#if canImport(Darwin)
    import Darwin
#elseif canImport(Glibc)
    import Glibc
#endif

extension Test::Test.Runner {
    @Suite(.hang)
    struct `Recording Tests` {}
}

extension Test::Test.Runner.`Recording Tests` {
    @Test
    func `what a test attaches is reported, and a suite's plan names it`() async {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("attaches", suite: "Suite")) {
            Test::Test.Attachment.record(.init(name: "note.txt", string: "hello"))
        }
        let (reporter, spy) = Test::Test.Reporter.Spy.make()
        _ = await Test::Test.Runner(reporter: reporter).run(registry.finalize())

        #expect(spy.events.first { $0.kind == .attachmentRecorded }?.attachment?.name == "note.txt")
        #expect(spy.events.first { $0.kind == .plan }?.payload?.contains("\"Suite\"") == true)
    }

    @Test
    func `an attachment outside a run goes to the shared collector`() {
        Test::Test.Attachment.record(.init(name: "outside.txt", string: "x"))

        #expect(Test::Test.Attachment.collector.drain().contains { $0.name == "outside.txt" })
    }

    @Test
    func `a required value that is missing or unequal keeps the comment`() async {
        var registry = Test::Test.Plan.Registry()
        registry.add(
            id: .stub("condition"),
            body: .sync { () throws(Test::Test.Body.Error) in
                do { try require(false, "condition") } catch {}
            }
        )
        registry.add(
            id: .stub("optional"),
            body: .sync { () throws(Test::Test.Body.Error) in
                do { _ = try require(Int?.none, "optional") } catch {}
            }
        )
        registry.add(
            id: .stub("equal"),
            body: .sync { () throws(Test::Test.Body.Error) in
                do { try require(1, equals: 2, "equal") } catch {}
            }
        )
        let (reporter, spy) = Test::Test.Reporter.Spy.make()
        let result = await Test::Test.Runner(reporter: reporter).run(registry.finalize())

        #expect(result.failed == 3)
        let comments = spy.events.filter { $0.kind == .expectationChecked }.compactMap { $0.expectation?.failure?.message.plain }
        #expect(comments.count == 3)
    }

    @Test
    func `a file the reporter cannot write is warned about once and the run goes on`() async {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("passes")) {}
        let reporter = Test::Test.Reporter.structured(to: "/dev/null/events.jsonl")

        let result = await Test::Test.Runner(reporter: reporter).run(registry.finalize())

        #expect(result.passed == 1)
    }

    @Test
    func `the errors of the stores say which path failed`() throws {
        try File.Directory.temporary { directory in
            let file = directory.path / "file"
            try File(file).write.atomic("x")
            let parent = file / "below"
            let below = parent / "value.json"

            #expect(throws: Test::Test.Snapshot.Storage.Error.self) {
                try Test::Test.Snapshot.Storage.write(bytes: [], to: below)
            }
            do throws(Test::Test.Snapshot.Storage.Error) {
                try Test::Test.Snapshot.Storage.write(bytes: [], to: below)
            } catch {
                #expect("\(error)".contains("\(parent)"))
            }
            do throws(Test::Test.Baseline.Storage.Error) {
                try Test::Test.Baseline.Storage.save(.init(durations: []), to: below)
            } catch {
                #expect("\(error)".contains("\(parent)"))
            }
        }
    }
}

extension Test::Test.Runner.`Recording Tests` {
    private actor Finishing: Test::Test.Reporter.Sink.Implementation {
        private(set) var finished = 0

        func send(_ event: Test::Test.Event) async {}
        func finish() async { finished += 1 }
    }

    @Test
    func `a run reports its plan before and its totals after the tests, and closes its sink once`() async {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("passes")) {}
        let plan = registry.finalize()
        let (reporter, spy) = Test::Test.Reporter.Spy.make()
        _ = await Test::Test.Runner(reporter: reporter).run(plan)

        let kinds = spy.events.map(\.kind).filter { $0 != .test.started && $0 != .test.ended }
        #expect(kinds == [.run.started, .planCreated, .plan, .run.ended, .summary])
        #expect(spy.events.last?.payload?.contains("\"passed\":1") == true)

        let sink = Finishing()
        _ = await Test::Test.Runner(reporter: .init { .init(sink) }).run(plan)
        #expect(await sink.finished == 1)
    }
}

#if canImport(Darwin) || canImport(Glibc)
    extension Test::Test.Runner.`Recording Tests` {
        @Test
        func `the plan names the commit and branch of the working directory, or null outside a repository`() async {
            await #expect(processExitsWith: .success) {
                try await File.Directory.temporary { (directory: File.Directory) async throws in
                    let moved = unsafe chdir(Swift.String(directory.path))
                    precondition(moved == 0, "the process moves to the directory")
                    func plan() async -> Swift.String {
                        let (reporter, spy) = Test::Test.Reporter.Spy.make()
                        _ = await Test::Test.Runner(reporter: reporter).run(Test::Test.Plan.Registry().finalize())
                        return spy.events.first { $0.kind == .plan }?.payload ?? ""
                    }

                    let outside = await plan()
                    precondition(outside.contains("\"sha\":null") && outside.contains("\"branch\":null"), outside)

                    let sha = Swift.String(repeating: "ab", count: 20)
                    let heads = directory.path / ".git" / "refs" / "heads"
                    try File.Directory(heads).create.recursive()
                    try File(directory.path / ".git" / "HEAD").write.atomic("ref: refs/heads/topic\n")
                    try File(heads / "topic").write.atomic("\(sha)\n")
                    let inside = await plan()
                    precondition(inside.contains("\"sha\":\"\(sha)\"") && inside.contains("\"branch\":\"topic\""), inside)

                    func git(_ head: Swift.String) throws -> Test::Test.Git {
                        try File(directory.path / ".git" / "HEAD").write.atomic(head)
                        return .capture()
                    }
                    let detached = try git("\(sha) \t\r\n")
                    precondition(detached.sha.map { "\($0)" } == sha && detached.branch == nil, "\(detached)")
                    let unborn = try git("ref: refs/heads/unborn\n")
                    precondition(unborn.sha == nil && unborn.branch.map { "\($0)" } == "refs/heads/unborn", "\(unborn)")
                    let tag = try git("ref: refs/tags/v1\n")
                    precondition(tag.sha == nil && tag.branch == nil, "\(tag)")
                    for head in ["ref: refs/heads/a\u{0}b\n", " \n", ""] {
                        let broken = try git(head)
                        precondition(broken.sha == nil && broken.branch == nil, head)
                    }
                    try File(directory.path / ".git" / "HEAD").delete()
                    try File.Directory(directory.path / ".git" / "HEAD").create.recursive()
                    let folder = Test::Test.Git.capture()
                    precondition(folder.sha == nil && folder.branch == nil, "a folder names no commit")
                }
            }
        }
    }
#endif
