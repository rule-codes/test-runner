import File_System
import Standard_Library_Extensions_Test_Support
import Test_Runner_Test_Support
import Testing

extension Test::Test.Snapshot.Storage {
    @Suite
    struct `Storage Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Snapshot.Storage.`Storage Tests`.Unit {
    @Test
    func `path is flat under .snapshots by default`() {
        let path = Test::Test.Snapshot.Storage.path(
            testFilePath: "/path/to/MyTests.swift",
            function: "testExample()",
            name: "my-snapshot",
            counter: 0,
            pathExtension: "json"
        )
        let pathString = Swift.String(path)
        #expect(pathString == Swift.String(File.Path("/path/to/.snapshots/my-snapshot.json")))
    }

    @Test
    func `path uses custom snapshot directory when provided`() {
        let customDir = File.Path("/custom/snapshots")
        let path = Test::Test.Snapshot.Storage.path(
            testFilePath: "/path/to/MyTests.swift",
            function: "testExample()",
            name: "my-snapshot",
            counter: 0,
            pathExtension: "json",
            directory: customDir
        )
        #expect(Swift.String(path) == Swift.String(File.Path("/custom/snapshots/my-snapshot.json")))
    }

    @Test
    func `path uses subdirectory when provided`() throws {
        let sub = File.Path.Component(unchecked: "PDF.Test.Snapshot")
        let path = Test::Test.Snapshot.Storage.path(
            testFilePath: "/path/to/Test.swift",
            function: "testExample()",
            name: "my-snapshot",
            counter: 0,
            pathExtension: "pdf",
            subdirectory: sub
        )
        let pathString = Swift.String(path)
        #expect(
            pathString
                == Swift.String(File.Path("/path/to/.snapshots/PDF.Test.Snapshot/my-snapshot.pdf"))
        )
    }

    @Test
    func `unnamed path uses function and counter`() {
        let path = Test::Test.Snapshot.Storage.path(
            testFilePath: "/path/to/Test.swift",
            function: "testFoo(bar:)",
            name: nil,
            counter: 3,
            pathExtension: "txt"
        )
        let pathString = Swift.String(path)
        #expect(pathString == Swift.String(File.Path("/path/to/.snapshots/testFoo.3.txt")))
    }

    @Test
    func `named path uses name directly without function prefix`() {
        let path = Test::Test.Snapshot.Storage.path(
            testFilePath: "/path/to/Test.swift",
            function: "testExample()",
            name: "user-profile",
            counter: 1,
            pathExtension: "json"
        )
        let pathString = Swift.String(path)
        #expect(pathString == Swift.String(File.Path("/path/to/.snapshots/user-profile.json")))
    }
}

extension Test::Test.Snapshot.Storage.`Storage Tests`.`Edge Case` {
    @Test
    func `subdirectory combined with custom snapshot directory`() throws {
        let sub = File.Path.Component(unchecked: "MyType")
        let path = Test::Test.Snapshot.Storage.path(
            testFilePath: "/path/to/Test.swift",
            function: "testExample()",
            name: "output",
            counter: 0,
            pathExtension: "txt",
            directory: File.Path("/custom"),
            subdirectory: sub
        )
        #expect(Swift.String(path) == Swift.String(File.Path("/custom/MyType/output.txt")))
    }
}

extension Test::Test.Snapshot.Storage.`Storage Tests`.`Edge Case` {
    @Test(arguments: [("a/b", "%a%2Fb%2Etxt"), ("a\u{0}", "%a%00%2Etxt"), ("plain", "plain.txt")])
    func `a name that no file can have is written in a form one can`(name: Swift.String, file: Swift.String) {
        let named = Test::Test.Snapshot.Storage.path(testFilePath: "/d/T.swift", function: "f()", name: name, counter: 0, pathExtension: "txt")
        let unnamed = Test::Test.Snapshot.Storage.path(testFilePath: "/d/T.swift", function: name, name: nil, counter: 1, pathExtension: "txt")

        #expect(named.portable == "/d/.snapshots/\(file)")
        #expect(unnamed.portable == "/d/.snapshots/\(file.replacing(name == "plain" ? ".txt" : "%2Etxt", with: name == "plain" ? ".1.txt" : "%2E1%2Etxt"))")
    }

    @Test
    func `a test file without a folder keeps its snapshots below itself`() {
        let path = Test::Test.Snapshot.Storage.path(testFilePath: "/", function: "f", name: "n", counter: 0, pathExtension: "txt")

        #expect(path.portable == "/.snapshots/n.txt")
    }

    @Test(.hang)
    func `a reference is read as it was written, and is missing before`() throws {
        try File.Directory.temporary { directory in
            let path = directory.path / "a" / "b.txt"
            let bytes = "text".utf8.map(Byte.init(bitPattern:))
            #expect(Test::Test.Snapshot.Storage.reference(at: path) == nil)
            #expect(!Test::Test.Snapshot.Storage.exists(at: path))

            try Test::Test.Snapshot.Storage.write(bytes: bytes, to: path)

            #expect(Test::Test.Snapshot.Storage.reference(at: path) == bytes)
            #expect(Test::Test.Snapshot.Storage.exists(at: path))
            #expect(Test::Test.Snapshot.Storage.reference(at: directory.path) == nil)
        }
    }

    @Test
    func `each error says what failed, where and why`() {
        let path: File.Path = "/p"

        #expect("\(Test::Test.Snapshot.Storage.Error.readFailed(path: path, underlying: "u"))" == "Failed to read snapshot at '\(path)': u")
        #expect("\(Test::Test.Snapshot.Storage.Error.writeFailed(path: path, underlying: "u"))" == "Failed to write snapshot to '\(path)': u")
        #expect(
            "\(Test::Test.Snapshot.Storage.Error.directoryCreationFailed(path: path, underlying: "u"))" == "Failed to create snapshot directory '\(path)': u"
        )
        #expect("\(Test::Test.Baseline.Storage.Error.readFailed(path: path, underlying: "u"))" == "Failed to read baseline at '\(path)': u")
        #expect("\(Test::Test.Baseline.Storage.Error.writeFailed(path: path, underlying: "u"))" == "Failed to write baseline to '\(path)': u")
        #expect(
            "\(Test::Test.Baseline.Storage.Error.directoryCreationFailed(path: path, underlying: "u"))" == "Failed to create baseline directory '\(path)': u"
        )
        #expect(
            "\(Test::Test.Baseline.Storage.Error.baselineMissing(path: path))" == "No baseline exists at '\(path)' and recording mode is 'never'"
        )
    }
}
