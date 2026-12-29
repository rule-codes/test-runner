import Test_Runner_Test_Support
import Testing

extension Test::Test.Plan {
    @Suite
    struct `Plan Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension Test::Test.Plan.`Plan Tests`.Unit {
    @Test
    func `empty plan has isEmpty true and count zero`() {
        let registry = Test::Test.Plan.Registry()
        let plan = registry.finalize()
        #expect(plan.isEmpty)
        #expect(plan.count == 0)
    }

    @Test
    func `plan count matches added entries`() {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("test1"), body: .sync {})
        registry.add(id: .stub("test2"), body: .sync {})
        registry.add(id: .stub("test3"), body: .sync {})
        let plan = registry.finalize()
        #expect(plan.count == 3)
    }

    @Test
    func `filter by predicate returns matching entries`() {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("a", module: "ModuleA"), body: .sync {})
        registry.add(id: .stub("b", module: "ModuleB"), body: .sync {})
        registry.add(id: .stub("c", module: "ModuleA"), body: .sync {})
        let plan = registry.finalize()

        let filtered = plan.filter { $0.id.module == "ModuleA" }
        #expect(filtered.count == 2)
    }

    @Test
    func `filter by module returns correct entries`() {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("a", module: "Alpha"), body: .sync {})
        registry.add(id: .stub("b", module: "Beta"), body: .sync {})
        let plan = registry.finalize()

        let filtered = plan.filter(module: "Alpha")
        #expect(filtered.count == 1)
        #expect(filtered.entries[0].id.module == "Alpha")
    }

    @Test
    func `filter by tags returns tagged entries`() {
        var registry = Test::Test.Plan.Registry()
        registry.add(
            id: .stub("tagged"),
            modifiers: [.tag("smoke")],
            body: .sync {}
        )
        registry.add(
            id: .stub("untagged"),
            modifiers: [],
            body: .sync {}
        )
        let plan = registry.finalize()

        var tagFilter = Test::Test.Trait.Tags()
        tagFilter.insert("smoke")
        let filtered = plan.filter(tags: tagFilter)
        #expect(filtered.count == 1)
    }

    @Test
    func `sorted orders entries by ID`() {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("c"), body: .sync {})
        registry.add(id: .stub("a"), body: .sync {})
        registry.add(id: .stub("b"), body: .sync {})
        let plan = registry.finalize()

        let sorted = plan.sorted()
        #expect(sorted.entries[0].id.name == "a")
        #expect(sorted.entries[1].id.name == "b")
        #expect(sorted.entries[2].id.name == "c")
    }
}

extension Test::Test.Plan.`Plan Tests`.`Edge Case` {
    @Test
    func `filter returns empty when nothing matches`() {
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("test", module: "A"), body: .sync {})
        let plan = registry.finalize()

        let filtered = plan.filter(module: "NonExistent")
        #expect(filtered.isEmpty)
        #expect(filtered.count == 0)
    }
}

extension Test::Test.Plan.`Plan Tests`.Unit {
    @Test
    func `filter by tags keeps a test with any of the tags and drops the others`() {
        func tags(_ names: [Swift.String]) -> Test::Test.Trait.Tags {
            Test::Test.Trait.Collection(modifiers: names.map { .tag($0) }).tags
        }
        var registry = Test::Test.Plan.Registry()
        registry.add(id: .stub("both"), modifiers: [.tag("fast"), .tag("smoke")], body: .sync {})
        registry.add(id: .stub("one"), modifiers: [.tag("fast")], body: .sync {})
        registry.add(id: .stub("other"), modifiers: [.tag("slow")], body: .sync {})
        registry.add(id: .stub("none"), body: .sync {})
        let plan = registry.finalize()

        #expect(plan.filter(tags: tags(["fast", "smoke"])).entries.map(\.id.name).sorted() == ["both", "one"])
        #expect(plan.filter(tags: tags(["slow"])).entries.map(\.id.name) == ["other"])
        let untagged = plan.filter(tags: tags([]))
        #expect(untagged.isEmpty)
    }
}
