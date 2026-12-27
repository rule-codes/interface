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
                throw MacroExpansionErrorMessage(refusing: "Interface child descriptors must be literal strings")
            }
            return segment.content.text
        }
        guard case .argumentList(let arguments) = node.arguments,
            let first = arguments.first, first.label?.text == "preserving",
            declaration.is(EnumDeclSyntax.self) || declaration.is(StructDeclSyntax.self)
        else {
            throw MacroExpansionErrorMessage(refusing: "Interface child embeddings require a generated coproduct or embedding")
        }
        let preserving = try string(first.expression).split(separator: ",").map { "\($0): ~Swift::Copyable" }
        let access = declaration.modifiers.first { ["public", "package", "fileprivate"].contains($0.name.text) }.map { "\($0.name.text) " } ?? ""
        let embedding = declaration.is(StructDeclSyntax.self)
        guard let owner = type.as(MemberTypeSyntax.self)?.baseType.trimmedDescription else {
            throw MacroExpansionErrorMessage(refusing: "Interface child embeddings require a type nested in the interface")
        }
        let result = declaration.as(StructDeclSyntax.self)?.genericParameterClause?.parameters.first?.name.text ?? "Self"
        return try arguments.dropFirst().map { argument throws(MacroExpansionErrorMessage) -> DeclSyntax in
            var elements = argument.expression.as(TupleExprSyntax.self)?.elements.makeIterator()
            guard let first = elements?.next(), let second = elements?.next(), let third = elements?.next(), elements?.next() == nil else {
                throw MacroExpansionErrorMessage(refusing: "Interface child embeddings require (case, parameter, child alias)")
            }
            let name = try string(first.expression)
            let parameter = try string(second.expression)
            let alias = try string(third.expression)
            let call = "\(owner).\(alias).Call"
            let constraints = (preserving + ["\(parameter) == \(call)"]).joined(separator: ", ")
            let body = embedding ? "embed(.\(name)($0))" : "Self.\(name)($0)"
            return DeclSyntax(
                source: """
                    extension \(type.trimmedDescription) where \(constraints) {
                        \(access)\(embedding ? "" : "static ")var \(name): \(call).Embedding<\(result)> {
                            .init { \(body) }
                        }
                    }
                    """
            )
        }.compactMap { $0.as(ExtensionDeclSyntax.self) }
    }
}

extension Embeddings {
    static var formatMode: FormatMode { .disabled }
}
