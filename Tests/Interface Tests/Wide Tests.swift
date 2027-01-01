import Interface
import Interface_Answers
import Standard_Library_Extensions_Test_Support
import Testing

@Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
struct Wide: Wide.Interface, Sendable {
    protocol Interface {
        func f1() async -> String
        func f2() async -> String
        func f3() async -> String
        func f4() async -> String
        func f5() async -> String
        func f6() async -> String
        func f7() async -> String
        func f8() async -> String
        func f9() async -> String
        func f10() async -> String
        func f11() async -> String
        func f12() async -> String
        func f13() async -> String
        func f14() async -> String
        func f15() async -> String
        func f16() async -> String
        func f17() async -> String
        func f18() async -> String
        func f19() async -> String
        func f20() async -> String
        func f21() async -> String
        func f22() async -> String
        func f23() async -> String
        func f24() async -> String
        func f25() async -> String
        func f26() async -> String
        func f27() async -> String
        func f28() async -> String
        func f29() async -> String
        func f30() async -> String
        func f31() async -> String
        func f32() async -> String
        func f33() async -> String
        func f34() async -> String
        func f35() async -> String
        func f36() async -> String
        func f37() async -> String
        func f38() async -> String
        func f39() async -> String
        func f40() async -> String
        func f41() async -> String
        func f42() async -> String
        func f43() async -> String
        func f44() async -> String
        func f45() async -> String
        func f46() async -> String
        func f47() async -> String
        func f48() async -> String
    }
}

extension Wide {
    static let named = Self(
        f1: { _ in "f1" },
        f2: { _ in "f2" },
        f3: { _ in "f3" },
        f4: { _ in "f4" },
        f5: { _ in "f5" },
        f6: { _ in "f6" },
        f7: { _ in "f7" },
        f8: { _ in "f8" },
        f9: { _ in "f9" },
        f10: { _ in "f10" },
        f11: { _ in "f11" },
        f12: { _ in "f12" },
        f13: { _ in "f13" },
        f14: { _ in "f14" },
        f15: { _ in "f15" },
        f16: { _ in "f16" },
        f17: { _ in "f17" },
        f18: { _ in "f18" },
        f19: { _ in "f19" },
        f20: { _ in "f20" },
        f21: { _ in "f21" },
        f22: { _ in "f22" },
        f23: { _ in "f23" },
        f24: { _ in "f24" },
        f25: { _ in "f25" },
        f26: { _ in "f26" },
        f27: { _ in "f27" },
        f28: { _ in "f28" },
        f29: { _ in "f29" },
        f30: { _ in "f30" },
        f31: { _ in "f31" },
        f32: { _ in "f32" },
        f33: { _ in "f33" },
        f34: { _ in "f34" },
        f35: { _ in "f35" },
        f36: { _ in "f36" },
        f37: { _ in "f37" },
        f38: { _ in "f38" },
        f39: { _ in "f39" },
        f40: { _ in "f40" },
        f41: { _ in "f41" },
        f42: { _ in "f42" },
        f43: { _ in "f43" },
        f44: { _ in "f44" },
        f45: { _ in "f45" },
        f46: { _ in "f46" },
        f47: { _ in "f47" },
        f48: { _ in "f48" }
    )
}

@Suite
struct `Wide Tests` {
    @Test(.hang)
    func `an interface of many operations is built within the stack of a pool thread`() async {
        let wide = Wide(answering: Interface.Forward(.named))

        #expect(await wide.f1() == "f1")
        #expect(await wide.f24() == "f24")
        #expect(await wide.f48() == "f48")
    }
}
