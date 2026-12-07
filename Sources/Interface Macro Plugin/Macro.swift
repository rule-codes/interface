import Algebra_Shape_Macro_Support
import Operation_Syntax
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

public struct Macro: MemberMacro, ExtensionMacro {
}

extension Macro {
    public static func expansion(
        of node: AttributeSyntax,
        attachedTo declaration: some DeclGroupSyntax,
        providingExtensionsOf type: some TypeSyntaxProtocol,
        conformingTo protocols: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws(MacroExpansionErrorMessage) -> [ExtensionDeclSyntax] {
        guard let owner = declaration.as(StructDeclSyntax.self), let semantic = Self.semantic(of: owner) else { return [] }
        guard case .reified = try Interface.Form(node) else { return [] }
        let signature = try Self.analysis(of: semantic, owner: TypeSyntax(type), form: .reified)
        let conformances = ["Interface::Interface.Structured"] + (signature.run == nil ? [] : ["Interface::Interface.Primary"])
        do {
            return [try ExtensionDeclSyntax("extension \(type): \(raw: conformances.joined(separator: ", ")) {}")]
        } catch {
            throw MacroExpansionErrorMessage(String(describing: error))
        }
    }

    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws(MacroExpansionErrorMessage) -> [DeclSyntax] {
        guard let owner = declaration.as(StructDeclSyntax.self) else { return [] }
        guard Self.conformsToSemantic(owner) else {
            throw MacroExpansionErrorMessage(
                "@Interface requires `\(owner.name.text)` to declare conformance to its own `Interface`; it is the model of its signature."
            )
        }
        guard let semantic = Self.semantic(of: owner) else {
            throw MacroExpansionErrorMessage(
                "@Interface on a struct requires a nested semantic protocol named `Interface`."
            )
        }
        let name =
            owner.inheritanceClause?.inheritedTypes.lazy.compactMap { inherited -> TypeSyntax? in
                guard let member = inherited.type.as(MemberTypeSyntax.self),
                    member.name.text == semantic.name.text
                else { return nil }
                return member.baseType.trimmed
            }.first ?? TypeSyntax(IdentifierTypeSyntax(name: owner.name.trimmed))
        let form = try Interface.Form(node)
        let analysis = try Self.analysis(of: semantic, owner: name, form: form)
        guard
            !semantic.attributes.contains(where: {
                $0.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "Operations"
            })
        else {
            throw MacroExpansionErrorMessage("@Interface composes its operation symbols; forward input capabilities on @Interface instead of attaching @Operations to its signature.")
        }
        let input: Operation.Derivation.Input
        do {
            input = try Operation.Derivation.Input(node)
        } catch {
            throw MacroExpansionErrorMessage(String(describing: error))
        }
        if case .direct = form, !input.attributes.isEmpty || !input.conformances.isEmpty {
            throw MacroExpansionErrorMessage(
                "@Interface(.direct) derives no `Input`, so `inputConformances` and `inputAttributes` have nothing to apply to."
            )
        }
        return Interface.Derivation.members(
            of: analysis,
            form: form,
            sendable: Algebra.Shape.Syntax.Conformance.contains("Sendable", in: owner),
            inputAttributes: input.attributes,
            inputConformances: input.conformances
        )
    }

    private static func conformsToSemantic(_ owner: StructDeclSyntax) -> Bool {
        owner.inheritanceClause?.inheritedTypes.contains { inherited in
            let name =
                inherited.type.as(MemberTypeSyntax.self)?.name.text
                ?? inherited.type.as(IdentifierTypeSyntax.self)?.name.text
            return name.map { ["Interface", "`Interface`", "Protocol", "`Protocol`"].contains($0) } ?? false
        } ?? false
    }

    private static func semantic(of owner: StructDeclSyntax) -> ProtocolDeclSyntax? {
        owner.memberBlock.members.lazy.compactMap {
            $0.decl.as(ProtocolDeclSyntax.self)
        }.first(where: Self.isSemantic)
    }

    private static func isSemantic(_ declaration: ProtocolDeclSyntax) -> Bool {
        let spelling = declaration.name.text
        let name =
            spelling.first == "`" && spelling.last == "`"
            ? String(spelling.dropFirst().dropLast())
            : spelling
        return name == "Interface" || name == "Protocol"
    }

    private static func analysis(
        of declaration: ProtocolDeclSyntax,
        owner: TypeSyntax,
        form: Interface.Form
    ) throws(MacroExpansionErrorMessage) -> Interface.Analysis {
        let signature = Interface.Analysis(declaration: declaration, owner: owner, form: form)
        guard signature.diagnostics.isEmpty else {
            throw MacroExpansionErrorMessage(
                "@Interface cannot derive this finite signature: \(signature.diagnostics.joined(separator: "; "))."
            )
        }
        return signature
    }
}
