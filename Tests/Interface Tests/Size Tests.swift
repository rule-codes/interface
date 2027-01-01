import Interface
import Standard_Library_Extensions_Test_Support
import Testing

@Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Bay: Bay.Interface, Sendable {
    protocol Interface {
        func f1() async -> String?
        func f2() async -> String?
        func f3() async -> String?
        func f4() async -> String?
        func f5() async -> String?
        func f6() async -> String?
        func f7() async -> String?
        func f8() async -> String?
        func f9() async -> String?
        func f10() async -> String?
        func f11() async -> String?
        func f12() async -> String?
        func f13() async -> String?
        func f14() async -> String?
        func f15() async -> String?
        func f16() async -> String?
    }
}

@Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Aisle: Aisle.Interface, Sendable {
    protocol Interface {
        var b1: Bay { get }
        var b2: Bay { get }
        var b3: Bay { get }
        var b4: Bay { get }
        var b5: Bay { get }
        var b6: Bay { get }
        var b7: Bay { get }
        var b8: Bay { get }
        func close(at hour: Int) async -> String?
    }
}

@Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Warehouse: Warehouse.Interface, Sendable {
    protocol Interface {
        var a1: Aisle { get }
        var a2: Aisle { get }
        var a3: Aisle { get }
        var a4: Aisle { get }
        var a5: Aisle { get }
        var a6: Aisle { get }
        var a7: Aisle { get }
        var a8: Aisle { get }
        var a9: Aisle { get }
        var a10: Aisle { get }
    }
}

@Suite struct `Size Tests` {}

extension `Size Tests` {
    static let bound = MemoryLayout<Int>.size

    @concurrent
    static func made() async -> Warehouse {
        Warehouse(answering: Interface.Unimplemented.Answer<Warehouse> { _ in })
    }
}

extension `Size Tests` {
    @Test
    func `an interface has the size of one reference, whatever stands below it`() {
        #expect(MemoryLayout<Bay>.size <= Self.bound)
        #expect(MemoryLayout<Aisle>.size <= Self.bound)
        #expect(MemoryLayout<Warehouse>.size <= Self.bound)
        #expect(MemoryLayout<Large>.size <= Self.bound)
    }

    @Test(.hang)
    func `an interface of 1,290 operations is made on a thread of the cooperative pool`() async {
        #expect(await Self.made().a10.b8.f16() == nil)
    }
}
