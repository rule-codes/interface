import SwiftSyntax

extension Interface.Analysis {
    public struct Child {
        let declaration: VariableDeclSyntax
        public let name: TokenSyntax
        public let domain: TypeSyntax
        let index: Int
    }
}

extension Interface.Analysis.Child {
    var alias: String { "_InterfaceChild\(index)" }

    func type(in owner: String) -> String { "\(owner).\(alias)" }

    func call(in owner: String) -> String { "\(type(in: owner)).Call" }
}
