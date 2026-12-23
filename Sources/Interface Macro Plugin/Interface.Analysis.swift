import Algebra_Shape_Syntax
import Operation_Syntax
import Product_Syntax
import SwiftSyntax

extension Interface {
    public struct Analysis {
        let declaration: ProtocolDeclSyntax
        let owner: TypeSyntax
        public let product: Algebra.Shape.Syntax.Requirements
        let operations: Operation.Analysis
        public let children: [Child]
        public let diagnostics: [String]

        public init(
            declaration: ProtocolDeclSyntax,
            owner: TypeSyntax,
            form: Interface.Form = .reified,
            declared: Set<String> = []
        ) {
            self.declaration = declaration
            self.owner = owner
            let product = Algebra.Shape.Syntax.Requirements(declaration)
            self.product = product
            operations = Operation.Analysis(declaration: declaration, owner: owner, shadowed: declared, derived: ["Input", "Output", "Failure", "Application"])

            var reasons = product.diagnostics + operations.diagnostics
            if case .reified = form {
                let refusals = Set(operations.symbols.flatMap(\.refusals))
                reasons += Operation.Derivation.diagnostics(of: operations).map {
                    refusals.contains($0)
                        ? "\($0). `@Interface(.direct)` gives closures that take the declared parameters, without `Call`"
                        : $0
                }
            }
            if declaration.inheritanceClause != nil {
                reasons.append("inherited protocols are not a closed finite signature")
            }
            var domains: [String: TypeSyntax] = [:]
            for coordinate in product.associatedTypes {
                guard let domain = Self.domain(of: coordinate) else {
                    reasons.append("`\(coordinate.declaration.trimmedDescription)` does not name a child semantic protocol")
                    continue
                }
                domains[coordinate.name.text] = domain
            }

            var usedDomains: Set<String> = []
            var recognizedChildren: [Child] = []
            for property in product.properties {
                if let associated = property.type.as(IdentifierTypeSyntax.self),
                    associated.moduleSelector == nil,
                    associated.genericArgumentClause == nil,
                    let domain = domains[associated.name.text]
                {
                    usedDomains.insert(associated.name.text)
                    recognizedChildren.append(Child(declaration: property.declaration, name: property.name, domain: domain, index: recognizedChildren.count))
                } else {
                    if let reason = Self.refusal(ofChild: property.name.text, type: property.type) {
                        reasons.append(reason)
                    }
                    recognizedChildren.append(
                        Child(declaration: property.declaration, name: property.name, domain: property.type.trimmed, index: recognizedChildren.count)
                    )
                }
            }
            for coordinate in product.associatedTypes where !usedDomains.contains(coordinate.name.text) {
                reasons.append("`\(coordinate.name.text)` has no getter coordinate")
            }
            children = recognizedChildren
            diagnostics = reasons + Self.refusals(in: declaration, operations: operations, children: recognizedChildren, form: form, declared: declared)
        }
    }
}

extension Interface.Analysis {
    var algebra: Algebra.Shape.Interface {
        get throws(Algebra.Shape.Failure) {
            do {
                return try Algebra.Shape.Interface(
                    signature: operations.algebra,
                    children: Algebra.Shape.Record(children.map { .init($0.name.text, Algebra.Shape.Syntax.Expression($0.domain, parameters: []).algebra) })
                )
            } catch {
                throw Algebra.Shape.Failure(String(describing: error))
            }
        }
    }

    public var symbols: [Operation.Analysis.Symbol] { operations.symbols }

    var run: Operation.Analysis.Symbol? { symbols.first { $0.isPrimary && $0.variant == nil } }

    fileprivate static func domain(
        of associated: Algebra.Shape.Syntax.Requirements.Associated
    ) -> TypeSyntax? {
        guard
            associated.declaration.inheritanceClause?.inheritedTypes.count == 1,
            let inherited = associated.constraint,
            let semantic = inherited.as(MemberTypeSyntax.self),
            ["Interface", "`Interface`", "Protocol", "`Protocol`"].contains(semantic.name.text),
            semantic.genericArgumentClause == nil
        else { return nil }
        return semantic.baseType
    }
}
