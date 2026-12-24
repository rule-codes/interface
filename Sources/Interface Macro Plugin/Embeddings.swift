import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

struct Embeddings: ExtensionMacro {
}

extension Embeddings {
    static func expansion(
        of node: AttributeSyntax,
        attachedTo declaration: some DeclGroupSyntax,
        providingExtensionsOf type: some TypeSyntaxProtocol,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws(MacroExpansionErrorMessage) -> [ExtensionDeclSyntax] {
        func string(_ expression: ExprSyntax) throws(MacroExpansionErrorMessage) -> String {
            guard let literal = expression.as(StringLiteralExprSyntax.self), literal.segments.count == 1,
                let segment = literal.segments.first?.as(StringSegmentSyntax.self)
            else {
                throw MacroExpansionErrorMessage("Interface child descriptors must be literal strings")
            }
            return segment.content.text
        }
        guard case .argumentList(let arguments) = node.arguments,
            let first = arguments.first, first.label?.text == "preserving",
            declaration.is(EnumDeclSyntax.self) || declaration.is(StructDeclSyntax.self)
        else {
            throw MacroExpansionErrorMessage("Interface child embeddings require a generated coproduct or embedding")
        }
        let preserving = try string(first.expression).split(separator: ",").map { "\($0): ~Swift::Copyable" }
        let access = declaration.modifiers.first { ["public", "package", "fileprivate"].contains($0.name.text) }.map { "\($0.name.text) " } ?? ""
        let embedding = declaration.is(StructDeclSyntax.self)
        guard let owner = type.as(MemberTypeSyntax.self)?.baseType.trimmedDescription else {
            throw MacroExpansionErrorMessage("Interface child embeddings require a type nested in the interface")
        }
        let result = declaration.as(StructDeclSyntax.self)?.genericParameterClause?.parameters.first?.name.text ?? "Self"
        return try arguments.dropFirst().map { argument throws(MacroExpansionErrorMessage) -> ExtensionDeclSyntax in
            guard let tuple = argument.expression.as(TupleExprSyntax.self), tuple.elements.count == 3 else {
                throw MacroExpansionErrorMessage("Interface child embeddings require (case, parameter, child alias)")
            }
            let parts = try tuple.elements.map { element throws(MacroExpansionErrorMessage) -> String in try string(element.expression) }
            let name = parts[0]
            let parameter = parts[1]
            let call = "\(owner).\(parts[2]).Call"
            let constraints = (preserving + ["\(parameter) == \(call)"]).joined(separator: ", ")
            let body = embedding ? "embed(.\(name)($0))" : "Self.\(name)($0)"
            do {
                return try ExtensionDeclSyntax(
                    """
                    extension \(type) where \(raw: constraints) {
                        \(raw: access)\(raw: embedding ? "" : "static ")var \(raw: name): \(raw: call).Embedding<\(raw: result)> {
                            .init { \(raw: body) }
                        }
                    }
                    """
                )
            } catch {
                throw MacroExpansionErrorMessage(String(describing: error))
            }
        }
    }
}

extension Embeddings {
    static var formatMode: FormatMode { .disabled }
}
