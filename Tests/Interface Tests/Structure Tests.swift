import Interface
import Operation
import Standard_Library_Extensions_Test_Support
import Testing

@Interface private struct StructureLeaf: StructureLeaf.Interface {
    protocol Interface { func callAsFunction(_ value: Int) -> Int }
}

@Interface private struct StructureOwner: StructureOwner.Interface {
    protocol Interface { var differentlyNamed: StructureLeaf { get } }
}

@Test func `interface coordinates preserve labels and project the original implementation`() {
    let domain = StructureOwner(differentlyNamed: StructureLeaf { $0.value + 1 })
    let child: StructureLeaf = StructureOwner.Structure.differentlyNamed.value.get(domain)
    #expect(child(41) == 42)
}

private func invokePrimary<Domain: Interface.Primary>(_ domain: Domain, _ input: consuming Domain.Primary.Input) async throws -> Domain.Primary.Output {
    try await Domain.Primary.run(domain, input)
}

@Test(.hang) func `primary coordinate uses the original operation and implementation`() async throws {
    let domain = StructureLeaf { $0.value + 1 }
    let value = try await invokePrimary(domain, .init(41))
    #expect(value == 42)
}

extension StructureLeaf.Run.Input: Hashable, Sendable {}

private protocol Named {
    static var names: [String] { get }
}

extension Interface.Empty: Named {
    static var names: [String] { [] }
}

extension Interface.Cons: Named where Head: Interface.Member, Tail: Named {
    static var names: [String] { [Head.name] + Tail.names }
}

extension Interface.Join: Named where Left: Named, Right: Named {
    static var names: [String] { Left.names + Right.names }
}

private func names<Owner: Interface.Structured>(_: Owner.Type) -> [String] where Owner.Structure.Members: Named {
    Owner.Structure.Members.names
}

@Test func `the table lists the children in declaration order`() {
    #expect(names(StructureOwner.self) == ["differentlyNamed"])
    #expect(names(StructureLeaf.self).isEmpty)
}

@Interface private struct ReturnOwner: ReturnOwner.Interface {
    protocol Interface {
        func send(_ text: String)
        func count() -> Int
        func clear() async
    }
}

private protocol Told {
    static var told: String { get }
}

extension Operation::Operation.Return.Nothing: Told {
    static var told: String { "nothing" }
}

extension Operation::Operation.Return.Value: Told {
    static var told: String { "\(Output.self)" }
}

private protocol Tellers {
    static var told: [String] { get }
}

extension Interface.Empty: Tellers {
    static var told: [String] { [] }
}

extension Interface.Cons: Tellers where Head: Interface.Operation.Declared, Head.Returned: Told, Tail: Tellers {
    static var told: [String] { [Head.Returned.told] + Tail.told }
}

extension Interface.Join: Tellers where Left: Tellers, Right: Tellers {
    static var told: [String] { Left.told + Right.told }
}

private func told<Owner: Interface.Structured>(_: Owner.Type) -> [String] where Owner.Structure.Operations: Tellers {
    Owner.Structure.Operations.told
}

@Test func `a fold tells an operation with no output from one with an output`() {
    #expect(told(ReturnOwner.self) == ["nothing", "Int", "nothing"])
}

@Interface private struct PartOwner: PartOwner.Interface {
    protocol Interface {
        func count() -> Int
        func clear() async
    }
}

extension PartOwner.Structure {
    fileprivate typealias Offered = Interface::Interface.Offer<Interface::Interface.Cons<PartOwner.Count, Interface::Interface.Empty<PartOwner>>, Members>
}

private func offered<Owner: Interface.Structured>(_: Owner.Type) -> [String] where Owner.Structure.Offered.Operations: Tellers {
    Owner.Structure.Offered.Operations.told
}

@Test func `an interface offers its whole table unless it states another`() {
    #expect(offered(ReturnOwner.self) == told(ReturnOwner.self))
    #expect(offered(PartOwner.self) == ["Int"])
}

@Interface private struct OfferedOwner: OfferedOwner.Interface {
    protocol Interface { func offered() -> Int }
}

@Test func `an operation named offered keeps apart from the offered table`() {
    let domain = OfferedOwner { _ in 42 }
    #expect(domain.offered() == 42)
    #expect(OfferedOwner.Offered.name == "offered")
    #expect(offered(OfferedOwner.self) == ["Int"])
}
