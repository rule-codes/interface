import Interface
import Interface_Test_Support
import Standard_Library_Extensions_Test_Support
import Testing

@Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Desk: Desk.Interface, Sendable {
    protocol Interface {
        var drawer: Drawer { get }
        func open(_ key: Int) async throws(Drawer.Locked) -> String
        func width() -> Int
        func close() async
    }
}

@Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Drawer: Drawer.Interface, Sendable {
    protocol Interface {
        func open(_ key: Int) async throws(Drawer.Locked) -> String
    }

    struct Locked: Swift.Error, Hashable {}
}

@Suite struct `Interface.Replaced Tests` {
    static let desk = Desk(
        open: { input throws(Drawer.Locked) in "desk \(input.key)" },
        width: { _ in 120 },
        close: { _ in },
        drawer: Drawer(open: { input throws(Drawer.Locked) in "drawer \(input.key)" })
    )

    @Test(.hang)
    func `one operation is replaced, and the others and those of a child answer as before`() async throws {
        let locked = Desk(answering: Interface.Replaced(Self.desk, Desk.Open.self) { _ throws(Drawer.Locked) in throw Drawer.Locked() })
        await #expect(throws: Drawer.Locked()) { try await locked.open(1) }
        #expect(locked.width() == 120)
        #expect(try await locked.drawer.open(2) == "drawer 2")
        #expect(try await Self.desk.open(1) == "desk 1")
    }

    @Test(.hang)
    func `a replacement can ask the implementation it takes the place of, and is replaced in turn`() async throws {
        let louder = Desk(
            answering: Interface.Replaced(Self.desk, Desk.Open.self) { input throws(Drawer.Locked) in try await Self.desk.open(input.key) + "!" }
        )
        let narrow = Desk(answering: Interface.Replaced(louder, Desk.Width.self) { _ in 80 })
        #expect(try await narrow.open(3) == "desk 3!")
        #expect(narrow.width() == 80)
        let silent = Desk(answering: Interface.Replaced(narrow, Desk.Open.self) { _ throws(Drawer.Locked) in "" })
        #expect(try await silent.open(3).isEmpty)
        #expect(silent.width() == 80)
    }
}
