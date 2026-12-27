import SwiftSyntax
import SwiftSyntaxMacros

extension Interface {
    public enum Form {
        case reified
        case concrete
        case direct
    }
}

extension Interface.Form {
    init(_ node: AttributeSyntax) throws(MacroExpansionErrorMessage) {
        guard let first = node.arguments?.as(LabeledExprListSyntax.self)?.first, first.label == nil else {
            self = .reified
            return
        }
        let access = first.expression.as(MemberAccessExprSyntax.self)
        let written = access.flatMap { access in
            access.base.map { ["Form", "Interface.Form", "Interface::Interface.Form"].contains($0.trimmedDescription) } ?? true
                ? access.declName.baseName.text
                : nil
        }
        switch written {
        case "reified":
            self = .reified

        case "concrete":
            self = .concrete

        case "direct":
            self = .direct

        default:
            throw MacroExpansionErrorMessage(
                refusing: "@Interface takes its form as `.reified`, `.concrete` or `.direct`, written out; `\(first.expression.trimmedDescription)` is none of them."
            )
        }
    }
}
