import SwiftSyntax

extension Interface.Analysis {
    public struct Child {
        let declaration: VariableDeclSyntax
        public let name: TokenSyntax
        public let domain: TypeSyntax
    }
}

extension Interface.Analysis.Child {
    var call: TypeSyntax {
        TypeSyntax(MemberTypeSyntax(baseType: domain, name: .identifier("Call")))
    }
}
