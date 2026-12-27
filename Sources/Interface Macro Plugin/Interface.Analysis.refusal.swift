import Operation_Syntax
import SwiftSyntax

extension Interface.Analysis {
    static func refusal(ofChild name: String, type: TypeSyntax) -> String? {
        let member = type.as(MemberTypeSyntax.self)
        let named =
            type.as(IdentifierTypeSyntax.self)?.name.text
            ?? (member?.baseType.trimmedDescription == "Swift" ? member?.name.text : nil)
        let interface = member != nil || named != nil
        guard !interface || named.map(Self.values.contains) == true else { return nil }
        return "`\(name)` is a `\(type.trimmedDescription)`, which is not an interface; a getter names a child interface, so write a value as a function"
    }

    static let generic = 127

    static let values: Set<String> = [
        "Array", "Bool", "Character", "Dictionary", "Double", "Float", "Int", "Int8", "Int16", "Int32", "Int64",
        "Optional", "Result", "Set", "String", "Substring", "UInt", "UInt8", "UInt16", "UInt32", "UInt64", "Void",
    ]

    static func refusals(
        in declaration: ProtocolDeclSyntax,
        operations: Operation.Analysis,
        children: [Child],
        form: Interface.Form,
        declared: Set<String>
    ) -> [String] {
        let generated: Set<String>
        let members: Set<String>
        let childNames: Set<String>
        var written: Set<String>
        var reasons: [String] = []
        switch form {
        case .direct:
            generated = ["Model", "Product"]
            members = ["product"]
            childNames = ["product"]
            written = generated

        case .reified, .concrete:
            generated = ["Call", "Coproduct", "Embedding", "Model", "Product", "Structure"]
            let primary = operations.symbols.contains { $0.isPrimary && $0.variant == nil }
            let aliases: Set<String> = primary ? ["Application", "Failure", "Input", "Output", "Primary", "Request"] : []
            members = Set(["call", "cases", "coproduct", "embed", "embedding", "folds", "model", "prisms", "product", "structure"])
                .union(aliases.map { $0.lowercased() })
            childNames = ["cases", "folds", "prisms", "product"]
            written = generated.union(aliases).union(["Function", "Returned"])
        }
        for name in declared.intersection(generated).sorted() {
            reasons.append("the struct declares `\(name)`, a name @Interface declares in it; rename the type")
        }
        for symbol in operations.symbols where !symbol.isPrimary && members.contains(symbol.case.filter { $0 != "`" }) {
            reasons.append("`\(symbol.signature.selector)` has a name @Interface declares; rename the operation")
        }
        for child in children where childNames.contains(child.name.text.filter { $0 != "`" }) {
            reasons.append("`\(child.name.text)` is a name @Interface declares; rename the child")
        }
        if form == .reified, operations.symbols.count + children.count > Self.generic {
            reasons.append(
                "`\(declaration.name.text)` holds more than \(Self.generic) operations and children, and a generic `Call` of that many crashes "
                    + "the Swift runtime; write `@Interface(.concrete)`"
            )
        }
        written.subtract(declared)
        let types =
            operations.symbols.flatMap { symbol in
                symbol.signature.parameters.map(\.type) + [symbol.signature.output] + (symbol.signature.failure.map { [$0] } ?? [])
            } + children.map(\.domain)
        var bare: Set<String> = []
        for type in types {
            Self.collectBareNames(in: Syntax(type), into: &bare)
        }
        for name in bare.intersection(written).sorted() {
            reasons.append(
                "`\(declaration.name.text)` names `\(name)`, which @Interface declares in the struct; write it with its module or enclosing type"
            )
        }
        if form != .direct {
            for symbol in operations.symbols {
                let output = symbol.signature.output.as(AttributedTypeSyntax.self)
                if output?.specifiers.contains(where: { $0.as(SimpleTypeSpecifierSyntax.self)?.specifier.text == "sending" }) == true {
                    reasons.append(
                        "`\(symbol.signature.selector)` returns a `sending` value, which a symbol's output cannot state; `@Interface(.direct)` keeps it"
                    )
                }
            }
        }
        return reasons
    }

    private static func collectBareNames(in node: Syntax, into names: inout Set<String>) {
        if let identifier = node.as(IdentifierTypeSyntax.self), identifier.moduleSelector == nil {
            names.insert(identifier.name.text.filter { $0 != "`" })
        }
        for child in node.children(viewMode: .sourceAccurate) {
            Self.collectBareNames(in: child, into: &names)
        }
    }
}
