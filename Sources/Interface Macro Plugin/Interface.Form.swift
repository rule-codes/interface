import SwiftSyntax
import SwiftSyntaxMacros

extension Interface {
    public enum Form {
        case reified
        case direct
    }
}

extension Interface.Form {
    init(_ node: AttributeSyntax) throws(MacroExpansionErrorMessage) {
        guard let first = node.arguments?.as(LabeledExprListSyntax.self)?.first, first.label == nil else {
            self = .reified
            return
        }
        switch first.expression.as(MemberAccessExprSyntax.self)?.declName.baseName.text {
        case "reified":
            self = .reified

        case "direct":
            self = .direct

        default:
            throw MacroExpansionErrorMessage(
                "@Interface takes its form as `.reified` or `.direct`, written out; `\(first.expression.trimmedDescription)` is neither."
            )
        }
    }
}
