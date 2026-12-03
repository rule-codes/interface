import Finite_Macro
import Interface
import Testing

@Interface(inputConformances: ["Finite::Finite.Enumerable", "Swift.CaseIterable", "Swift.Hashable", "Swift.Sendable"], inputAttributes: "@Finite", "@Representable")
struct Assessment: Assessment.Interface, Sendable {
    protocol Interface {
        func `het bezit rechtspersoonlijkheid`(
            `betreft het de staat`: Bool?,
            `betreft het een provincie`: Bool?,
            `betreft het een gemeente`: Bool?,
            `betreft het een waterschap`: Bool?,
            `heeft het verordenende bevoegdheid`: Bool?
        ) -> Bool?
    }
}

@Test private func `generated inputs have exhaustive finite enumeration`() {
    typealias Input = Assessment.`het bezit rechtspersoonlijkheid`.Input
    #expect(Input.count.rawValue == 243)
    #expect(Input.allCases.allSatisfy { $0.values.count == 5 })
    #expect(Set(Input.allCases.map(\.ordinal.rawValue)).count == 243)
    #expect(Input.allCases.allSatisfy { Input($0.ordinal)?.ordinal == $0.ordinal })
}

private typealias AssessmentInput = Assessment.`het bezit rechtspersoonlijkheid`.Input

@Test(arguments: AssessmentInput.allCases)
private func `finite inputs compose with interface and testing`(
    input: Assessment.`het bezit rechtspersoonlijkheid`.Input
) {
    #expect(
        Assessment { $0.`betreft het de staat` }.`het bezit rechtspersoonlijkheid`(input)
            == input.`betreft het de staat`
    )
}

private enum FiniteOperations {
    @Operations(inputConformances: ["Finite::Finite.Enumerable", "CaseIterable"], inputAttributes: "@Finite")
    protocol Signature {
        func evaluate(_ flag: Bool?) -> Bool?
        func empty() -> Bool
    }
}

@Test private func `zero and unary inputs use the same finite derivation`() {
    #expect(FiniteOperations.Empty.Input.count.rawValue == 1)
    #expect(FiniteOperations.Evaluate.Input.count.rawValue == 3)
    #expect(Array(FiniteOperations.Evaluate.Input.allCases.map(\.flag)) == [nil, false, true])
}

@Interface(inputAttributes: "@Representable")
private struct Texts: Texts.Interface {
    protocol Interface { func text(_ first: String, second: String) -> String }
}

@Test private func `explicitly selected representation uses its owning derivation`() {
    #expect(Array(Texts.Text.Input("first", second: "second").values) == ["first", "second"])
}

@Interface
private struct Ordinary: Ordinary.Interface {
    protocol Interface { func reserved(values: String) -> String }
}
@Test private func `ordinary inputs do not reserve another derivation's names`() {
    #expect(Ordinary.Reserved.Input(values: "kept").values == "kept")
}
