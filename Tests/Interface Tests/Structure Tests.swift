import Interface
import Operation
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

// swift-linter:disable:next untyped throws
// REASON: Operation.Operable.run, which this generic helper calls, is declared async throws
private func invokePrimary<Domain: Interface.Primary>(_ domain: Domain, _ input: consuming Domain.Primary.Input) async throws -> Domain.Primary.Output {
    try await Domain.Primary.run(domain, input)
}

@Test func `primary coordinate uses the original operation and implementation`() async throws {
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

private func told<Owner: Interface.Structured>(_: Owner.Type) -> [String] where Owner.Structure.Operations: Tellers {
    Owner.Structure.Operations.told
}

@Test func `a fold tells an operation with no output from one with an output`() {
    #expect(told(ReturnOwner.self) == ["nothing", "Int", "nothing"])
}
