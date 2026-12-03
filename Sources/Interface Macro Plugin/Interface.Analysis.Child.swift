import SwiftSyntax

extension Interface.Analysis {
    struct Child {
        let declaration: VariableDeclSyntax
        let name: TokenSyntax
        let domain: TypeSyntax
    }
}

extension Interface.Analysis.Child {
    var call: TypeSyntax {
        TypeSyntax(MemberTypeSyntax(baseType: domain, name: .identifier("Call")))
    }
}
