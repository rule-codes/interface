import Algebra_Shape_Syntax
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
        let form = try Interface.Form(node)
        guard form != .direct, Self.conformsToSemantic(owner), Self.globalActor(of: owner) == nil else { return [] }
        let signature = try Self.analysis(
            of: semantic,
            in: owner,
            owner: TypeSyntax(IdentifierTypeSyntax(name: .identifier(Interface.Derivation.owner))),
            form: form
        )
        let conformances = ["Interface::Interface.Structured"] + (signature.run == nil ? [] : ["Interface::Interface.Primary"])
        let source = "extension \(type.trimmedDescription): \(conformances.joined(separator: ", ")) {}"
        return [DeclSyntax(source: source)].compactMap { $0.as(ExtensionDeclSyntax.self) }
    }

    public static func expansion(
        of node: AttributeSyntax,
        providingMembersOf declaration: some DeclGroupSyntax,
        conformingTo _: [TypeSyntax],
        in context: some MacroExpansionContext
    ) throws(MacroExpansionErrorMessage) -> [DeclSyntax] {
        guard let owner = declaration.as(StructDeclSyntax.self) else {
            throw MacroExpansionErrorMessage(refusing: "@Interface applies to a struct, whose stored closures are its implementation.")
        }
        guard Self.conformsToSemantic(owner) else {
            throw MacroExpansionErrorMessage(
                refusing: "@Interface requires `\(owner.name.text)` to declare conformance to its own `Interface`; it is the model of its signature."
            )
        }
        guard let semantic = Self.semantic(of: owner) else {
            throw MacroExpansionErrorMessage(
                refusing: "@Interface on a struct requires a nested semantic protocol named `Interface`."
            )
        }
        let form = try Interface.Form(node)
        if form != .direct, let actor = Self.globalActor(of: owner) {
            throw MacroExpansionErrorMessage(
                refusing: "@Interface cannot derive `\(owner.name.text)` under `@\(actor)`; its symbols and calls are not isolated. Isolate the closures instead."
            )
        }
        let analysis = try Self.analysis(
            of: semantic,
            in: owner,
            owner: TypeSyntax(IdentifierTypeSyntax(name: .identifier(Interface.Derivation.owner))),
            form: form
        )
        let access = Self.access(of: semantic, in: owner, context: context)
        guard
            !semantic.attributes.contains(where: {
                $0.as(AttributeSyntax.self)?.attributeName.trimmedDescription == "Operations"
            })
        else {
            throw MacroExpansionErrorMessage(refusing: "@Interface composes its operation symbols; forward input capabilities on @Interface instead of attaching @Operations to its signature.")
        }
        let input: Operation.Derivation.Input
        do {
            input = try Operation.Derivation.Input(node)
        } catch {
            throw MacroExpansionErrorMessage(refusing: String(describing: error))
        }
        if case .direct = form, !input.attributes.isEmpty || !input.conformances.isEmpty {
            throw MacroExpansionErrorMessage(
                refusing: "@Interface(.direct) derives no `Input`, so `inputConformances` and `inputAttributes` have nothing to apply to."
            )
        }
        return Interface.Derivation.members(
            of: analysis,
            form: form,
            access: access,
            declared: Self.declared(in: owner),
            sendable: Algebra.Shape.Syntax.Conformance.contains("Sendable", in: owner),
            inputAttributes: input.attributes,
            inputConformances: input.conformances
        )
    }

    private static func conformsToSemantic(_ owner: StructDeclSyntax) -> Bool {
        owner.inheritanceClause?.inheritedTypes.contains { inherited in
            if let member = inherited.type.as(MemberTypeSyntax.self) {
                return Self.isSemantic(member.name.text) && Self.lastName(of: member.baseType) == Self.spelled(owner.name.text)
            }
            return inherited.type.as(IdentifierTypeSyntax.self).map { Self.isSemantic($0.name.text) } ?? false
        } ?? false
    }

    private static func lastName(of type: TypeSyntax) -> String? {
        let name = type.as(MemberTypeSyntax.self)?.name.text ?? type.as(IdentifierTypeSyntax.self)?.name.text
        return name.map(Self.spelled)
    }

    private static func globalActor(of owner: StructDeclSyntax) -> String? {
        owner.attributes.lazy.compactMap { element -> String? in
            guard let name = element.as(AttributeSyntax.self)?.attributeName, let last = Self.lastName(of: name) else { return nil }
            return last.hasSuffix("Actor") ? last : nil
        }.first
    }

    private static func access(
        of semantic: ProtocolDeclSyntax,
        in owner: StructDeclSyntax,
        context: some MacroExpansionContext
    ) -> String {
        let stated: Set<String> = ["public", "package", "internal", "fileprivate", "private"]
        if semantic.modifiers.contains(where: { stated.contains($0.name.text) }) {
            return Operation.Derivation.access(of: semantic)
        }
        func inherited(_ modifiers: DeclModifierListSyntax) -> String? {
            modifiers.first { stated.contains($0.name.text) }.map { ["public", "package"].contains($0.name.text) ? "\($0.name.text) " : "" }
        }
        return inherited(owner.modifiers)
            ?? context.lexicalContext.first?.as(ExtensionDeclSyntax.self).flatMap { inherited($0.modifiers) }
            ?? ""
    }

    private static func declared(in owner: StructDeclSyntax) -> Set<String> {
        Set(
            owner.memberBlock.members.compactMap { member -> String? in
                let declaration = member.decl
                if let protocolDeclaration = declaration.as(ProtocolDeclSyntax.self) {
                    return Self.isSemantic(protocolDeclaration.name.text) ? nil : Self.spelled(protocolDeclaration.name.text)
                }
                let name =
                    declaration.as(StructDeclSyntax.self)?.name.text
                    ?? declaration.as(EnumDeclSyntax.self)?.name.text
                    ?? declaration.as(ClassDeclSyntax.self)?.name.text
                    ?? declaration.as(ActorDeclSyntax.self)?.name.text
                    ?? declaration.as(TypeAliasDeclSyntax.self)?.name.text
                return name.map(Self.spelled)
            }
        )
    }

    private static func semantic(of owner: StructDeclSyntax) -> ProtocolDeclSyntax? {
        owner.memberBlock.members.lazy.compactMap {
            $0.decl.as(ProtocolDeclSyntax.self)
        }.first(where: Self.isSemantic)
    }

    private static func isSemantic(_ declaration: ProtocolDeclSyntax) -> Bool {
        Self.isSemantic(declaration.name.text)
    }

    private static func isSemantic(_ name: String) -> Bool {
        let name = Self.spelled(name)
        return name == "Interface" || name == "Protocol"
    }

    private static func spelled(_ name: String) -> String {
        name.filter { $0 != "`" }
    }

    private static func analysis(
        of declaration: ProtocolDeclSyntax,
        in type: StructDeclSyntax,
        owner: TypeSyntax,
        form: Interface.Form
    ) throws(MacroExpansionErrorMessage) -> Interface.Analysis {
        let signature = Interface.Analysis(declaration: declaration, owner: owner, form: form, declared: Self.declared(in: type))
        guard signature.diagnostics.isEmpty else {
            throw MacroExpansionErrorMessage(
                refusing: "@Interface cannot derive this finite signature: \(signature.diagnostics.joined(separator: "; "))."
            )
        }
        return signature
    }
}

extension Macro {
    public static var formatMode: FormatMode { .disabled }
}
