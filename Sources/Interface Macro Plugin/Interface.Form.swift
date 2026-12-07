import SwiftSyntax
import SwiftSyntaxMacros

extension Interface {
    /// What a closure of the interface receives: the operation's `Input`, or the declared parameters.
    enum Form {
        case reified
        case direct
    }
}

extension Interface.Form {
    /// The form an attribute states: its first argument, when that argument has no label.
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
