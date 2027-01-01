import Interface
import Standard_Library_Extensions_Test_Support
import Testing

@Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Rack: Rack.Interface, Sendable {
    protocol Interface {
        func find(title: String, year: Int) async throws(Rack.Missing) -> String
        func count() async -> Int
    }

    struct Missing: Swift.Error, Hashable {}
}

@Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Lending: Lending.Interface, Sendable {
    protocol Interface {
        func lend(_ title: String) async
    }
}

@Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Archive: Archive.Interface, Sendable {
    protocol Interface {
        var rack: Rack { get }
        var lending: Lending { get }
        func close(at hour: Int) async
    }
}

@Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Town: Town.Interface, Sendable {
    protocol Interface {
        var archive: Archive { get }
    }
}

@Suite struct `Concrete Tests` {}

extension `Concrete Tests` {
    static func crosses(_ value: some Hashable & Sendable) -> Int { value.hashValue }

    static let archive = Archive(
        close: { _ in },
        rack: Rack(find: { input throws(Rack.Missing) in "\(input.title) \(input.year)" }, count: { _ in 2 }),
        lending: Lending(lend: { _ in })
    )
}

extension `Concrete Tests` {
    @Test
    func `a call is a value that is copied, compared and kept in a set`() {
        let call: Archive.Call = .rack(.find(title: "Dune", year: 1965))
        let copies = [call, call]
        #expect(Set(copies + [.close(at: 5)]).count == 2)
        #expect(Self.crosses(call) == Self.crosses(copies[1]))
        #expect(call != .rack(.find(title: "Dune", year: 1966)))
    }

    @Test
    func `a call names each child and its operations in one step`() {
        #expect(Archive.Call.rack.find(title: "Dune", year: 1965) == .rack(.find(title: "Dune", year: 1965)))
        #expect(Town.Call.archive.lending.lend("Dune") == .archive(.lending(.lend("Dune"))))
    }

    @Test
    func `prisms and folds read the case of a call`() {
        let call = Archive.Call.rack(.count())
        #expect(Archive.Call.prisms.rack.extract(call) == .count())
        #expect(Archive.Call.prisms.lending.extract(call) == nil)
    }

    @Test
    func `an operation reads its input from a call and the interface runs one`() async throws {
        let call = Rack.Call.find(title: "Dune", year: 1965)
        #expect(Rack.Find.input(from: call) == .init(title: "Dune", year: 1965))
        #expect(Rack.Count.input(from: call) == nil)
        #expect(try await Self.archive.rack.find(title: "Dune", year: 1965) == "Dune 1965")
        try await Self.archive(.rack(call))
    }

    @Test(.hang)
    func `a change to a copy leaves the value it was copied from`() async {
        var copy = Self.archive
        copy.rack = Rack(find: { input throws(Rack.Missing) in input.title }, count: { _ in 3 })
        let other = Archive.Structure.rack.value.set(copy, Rack(find: { _ throws(Rack.Missing) in "" }, count: { _ in 4 }))
        #expect(await copy.rack.count() == 3)
        #expect(await other.rack.count() == 4)
        #expect(await Self.archive.rack.count() == 2)
        #expect(await Archive(copy.product).rack.count() == 3)
    }
}
