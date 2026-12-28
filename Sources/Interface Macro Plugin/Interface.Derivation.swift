import Algebra_Shape_Syntax
import Operation_Syntax
import Product_Syntax
import SwiftSyntax
import SwiftSyntaxBuilder

extension Interface {
    enum Derivation {}
}

extension Interface.Derivation {
    static let owner = "_InterfaceOwner"

    static func members(
        of signature: Interface.Analysis,
        form: Interface.Form = .reified,
        access: String = "",
        declared: Set<String> = [],
        sendable: Bool = false,
        inputAttributes: [AttributeSyntax] = [],
        inputConformances: [String] = []
    ) -> [DeclSyntax] {
        do throws(Algebra.Shape.Failure) {
            let aliases = ([("\(Self.owner)", "Self")] + signature.children.map { ($0.alias, $0.domain.trimmedDescription) })
                .map { DeclSyntax(source: "\(access)typealias \($0.0) = \($0.1)") }
            switch form {
            case .reified, .concrete:
                return try Self.requirements(of: signature) + aliases
                    + derive(
                        signature,
                        form: form,
                        access: access,
                        declared: declared,
                        sendable: sendable,
                        inputAttributes: inputAttributes,
                        inputConformances: inputConformances
                    )

            case .direct:
                return try aliases + direct(signature, access: access, sendable: sendable)
            }
        } catch {
            return [DeclSyntax(source: "#error(\(String(reflecting: String(describing: error))))")]
        }
    }

    private static func direct(_ signature: Interface.Analysis, access: String, sendable: Bool) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
        let functions = signature.product.functions
        let requirements =
            functions.map(\.declaration.trimmedDescription)
            + signature.children.map { "var \($0.name.text): \($0.type(in: Self.owner)) { get }" }
        let model = Self.model(requirements, access: access, sendable: sendable)
        let primaries = model.analysis.functions.filter { $0.name.text == "callAsFunction" }
        let calls = functions.map { function -> String in
            let renamed = Self.renamed(function.declaration, avoiding: ["product", "self"])
            let arguments = renamed.parameters.map { parameter in
                let first = parameter.declaration.firstName
                let label = first.tokenKind == .wildcard ? "" : "\(Operation.Signature.label(first)): "
                return label + parameter.forwarding.trimmedDescription
            }.joined(separator: ", ")
            let prefix =
                (renamed.isThrowing ? "try " : "")
                + (function.effects?.asyncSpecifier != nil ? "await " : "")
            let call = "\(prefix)product.\(function.name.text)(\(arguments))"
            return """
                \(access)func \(function.name.text)\(renamed.declaration.signature.trimmedDescription) {
                    \(function.isVoid ? call : "return \(call)")
                }
                """
        }
        return [model.declaration]
            + (try Self.storage(
                of: signature,
                model: model,
                form: .direct,
                unlabelled: primaries.count == 1 ? [primaries[0].storage] : [],
                access: access
            ) + calls).map(DeclSyntax.init(source:))
    }

    private static func requirements(of signature: Interface.Analysis) -> [DeclSyntax] {
        guard signature.symbols.contains(where: { $0.signature.effects?.asyncSpecifier != nil }) else { return [] }
        return [
            DeclSyntax(
                source: """
                    #if !hasFeature(NonisolatedNonsendingByDefault)
                    #error("@Interface with an async operation needs the upcoming feature NonisolatedNonsendingByDefault; enable it, or write @Interface(.direct)")
                    #endif
                    """
            )
        ]
    }

    private static func renamed(_ declaration: FunctionDeclSyntax, avoiding hidden: Set<String>) -> Operation.Signature {
        let used = Set(declaration.signature.parameterClause.parameters.map { Self.spelled(($0.secondName ?? $0.firstName).text) })
        var renamed = declaration
        renamed.signature.parameterClause.parameters = FunctionParameterListSyntax(
            declaration.signature.parameterClause.parameters.map { parameter in
                let internalName = Self.spelled((parameter.secondName ?? parameter.firstName).text)
                guard hidden.contains(internalName) else { return parameter }
                var name = "_" + internalName
                while used.contains(name) { name = "_" + name }
                var parameter = parameter
                parameter.firstName.trailingTrivia = .space
                parameter.secondName = .identifier(name)
                return parameter
            }
        )
        return Operation.Signature(renamed)
    }

    private static func derive(
        _ signature: Interface.Analysis,
        form: Interface.Form,
        access: String,
        declared: Set<String>,
        sendable: Bool,
        inputAttributes: [AttributeSyntax],
        inputConformances: [String]
    ) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
        let algebra = try signature.algebra
        let implementation: Algebra.Shape.Record
        let requests: Algebra.Shape.Record
        do {
            implementation = try algebra.implementation
            requests = try algebra.record(
                requesting: Algebra.Shape.Record(
                    signature.children.map {
                        .init($0.name.text, .atom(.init($0.call(in: Self.owner), scope: ["Swift"])))
                    }
                )
            )
        } catch {
            throw Algebra.Shape.Failure(String(describing: error))
        }

        let owner = signature.owner.trimmedDescription
        let model = try Self.model(of: signature, implementation: implementation, owner: owner, access: access, sendable: sendable)
        return (try Self.operations(of: signature, model: model, access: access, inputAttributes: inputAttributes, inputConformances: inputConformances))
            + [model.declaration]
            + (try Self.witnesses(of: signature, model: model, form: form, owner: owner, access: access, sendable: sendable))
            + Self.primary(of: signature, access: access, declared: declared)
            + (try Self.structure(of: signature, model: model, form: form, access: access))
            + [Self.interpreter(of: signature, access: access)]
            + Self.call(of: signature, requests: requests, form: form, access: access)
    }

    private static func operations(
        of signature: Interface.Analysis,
        model: Model,
        access: String,
        inputAttributes: [AttributeSyntax],
        inputConformances: [String]
    ) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
        let owner = signature.owner.trimmedDescription
        let functions: [String: String]
        do throws(Algebra.Shape.Failure) {
            functions = Dictionary(try model.analysis.storage().fields.map { ($0.name, $0.type) }) { first, _ in first }
        } catch {
            throw Algebra.Shape.Failure(String(describing: error))
        }
        var options = Operation.Derivation.Input(attributes: inputAttributes, conformances: inputConformances)
        options.access = access.isEmpty ? nil : String(access.dropLast())
        return Operation.Derivation.peers(
            of: signature.operations,
            input: options,
            conformances: { symbol in
                let effect = symbol.signature.effects?.asyncSpecifier == nil ? "Synchronous" : "Asynchronous"
                return ["Operation::Operation.Composed", "Interface::Interface.Operation.Declared"]
                    + (symbol.signature.effects?.asyncSpecifier == nil ? ["Operation::Operation.Synchronous"] : [])
                    + (symbol.transfers ? [] : ["Interface::Interface.Operation.\(effect)"])
            },
            members: { symbol in
                [
                    DeclSyntax(
                        source: """
                            \(access)typealias Call = \(owner).Call
                            \(access)static func call(_ input: consuming Input) -> Call { .\(symbol.case)(input) }
                            \(access)static func input(from call: consuming Call) -> Input? {
                                switch consume call {
                                case let .\(symbol.case)(application): return application.consume()
                                \(signature.symbols.count == 1 && signature.children.isEmpty ? "" : "default: return nil")
                                }
                            }
                            \(access)static func run(_ owner: \(owner), _ input: consuming Input)\(symbol.effects) -> Output {
                                \(symbol.signature.isVoid ? "" : "return ")\(symbol.prefix)owner.product.\(symbol.case)(input)
                            }
                            \(access)typealias Function = \(Self.isolation(of: symbol))\(functions[symbol.case] ?? "Swift.Never")
                            \(access)typealias Returned = Operation::Operation.Return.\(symbol.signature.isVoid ? "Nothing" : "Value<Output>")
                            \(access)static var name: Swift.String { \(String(reflecting: Self.spelled(symbol.variant == nil && !symbol.isPrimary ? symbol.signature.name.text : symbol.case))) }
                            \(symbol.transfers ? "" : "\(access)static func function(_ body: \(Self.isolation(of: symbol))@escaping @Sendable (Input)\(Self.effects(of: symbol)) -> Output) -> Function { body }")
                            """
                    )
                ]
            },
            modifier: access
        )
    }

    private static func isolation(of symbol: Operation.Analysis.Symbol) -> String {
        symbol.signature.effects?.asyncSpecifier == nil || symbol.transfers ? "" : "nonisolated(nonsending) "
    }

    private static func effects(of symbol: Operation.Analysis.Symbol) -> String {
        (symbol.signature.effects?.asyncSpecifier == nil ? "" : " async") + " throws(Failure)"
    }

    private static func structure(
        of signature: Interface.Analysis,
        model: Model,
        form: Interface.Form,
        access: String
    ) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
        let owner = signature.owner.trimmedDescription
        let children = signature.children.map { child in
            """
            \(access)enum \(child.name.trimmedDescription): Interface::Interface.Member {
                \(access)typealias Owner = \(owner)
                \(access)typealias Value = \(child.type(in: owner))
                \(access)static var name: Swift.String { \(String(reflecting: Self.spelled(child.name.text))) }
                \(access)static var value: Optic::Optic<Owner, Owner, Value, Value>.Lens.Sendable {
                    .init(
                        get: { (owner: Owner) -> Value in owner.\(child.name.trimmedDescription) },
                        set: { (owner: Owner, value: Value) -> Owner in
                            var owner = owner
                            owner.\(child.name.trimmedDescription) = value
                            return owner
                        }
                    )
                }
                \(access)static var calls: Optic::Optic<\(owner).Call, \(owner).Call, \(child.call(in: owner)), \(child.call(in: owner))>.Prism.Sendable {
                    .init(
                        embed: { (call: consuming \(child.call(in: owner))) -> \(owner).Call in .\(child.name.trimmedDescription)(call) },
                        extract: { (call: consuming \(owner).Call) -> \(child.call(in: owner))? in
                            switch consume call {
                            case let .\(child.name.trimmedDescription)(child): return child
                            \(signature.symbols.isEmpty && signature.children.count == 1 ? "" : "default: return nil")
                            }
                        }
                    )
                }
            }
            """
        }.joined(separator: "\n")
        let empty = "Interface::Interface.Empty<\(owner)>"
        let children_ = Self.tree(signature.children.map { $0 })
        let symbols = Self.tree(signature.symbols.map { $0 })
        let members = Self.table(children_, empty: empty) { "\(owner).Structure.\($0.name.trimmedDescription)" }
        let operations = Self.table(symbols, empty: empty) { "\(owner).\($0.name)" }
        let functions = Self.values(symbols) { "\(owner).\($0.name).Function" }
        let values = Self.values(children_) { $0.domain.trimmedDescription }
        let construction: String
        do throws(Algebra.Shape.Failure) {
            let record = try model.analysis.storage()
            construction = Self.construction(of: record)
        } catch {
            throw Algebra.Shape.Failure(String(describing: error))
        }
        let bindings =
            Self.bindings(of: Self.tree(signature.symbols.map(\.case)), from: "_functions")
            + Self.bindings(of: Self.tree(signature.children.map(\.name.text)), from: "_children")
        return [
            DeclSyntax(
                source: """
                    \(access)enum Structure: Interface::Interface.Table {
                        \(access)typealias Owner = \(owner)
                        \(access)typealias Operations = \(operations)
                        \(access)typealias Members = \(members)
                    \(children)
                    }
                    """
            ),
            DeclSyntax(
                source: """
                    \(access)init(functions _functions: \(functions), children _children: \(values)) {
                        \(bindings.joined(separator: "\n"))
                        \(Self.assignment(of: construction, form: form))
                    }
                    """
            ),
        ]
    }

    private static func tree<Element>(_ elements: [Element]) -> Interface.Tree<Element> {
        guard let first = elements.first else { return .empty }
        let half = elements.count / 2
        guard half > 0 else { return .one(first) }
        return .join(Self.tree(Array(elements.prefix(half))), Self.tree(Array(elements.dropFirst(half))))
    }

    private static func table<Element>(_ tree: Interface.Tree<Element>, empty: String, _ name: (Element) -> String) -> String {
        switch tree {
        case .empty: empty
        case .one(let element): "Interface::Interface.Cons<\(name(element)), \(empty)>"
        case .join(let left, let right): "Interface::Interface.Join<\(Self.table(left, empty: empty, name)), \(Self.table(right, empty: empty, name))>"
        }
    }

    private static func values<Element>(_ tree: Interface.Tree<Element>, _ type: (Element) -> String) -> String {
        switch tree {
        case .empty: "Swift.Void"
        case .one(let element): "Interface::Interface.Values<\(type(element)), Swift.Void>"
        case .join(let left, let right): "Interface::Interface.Values<\(Self.values(left, type)), \(Self.values(right, type))>"
        }
    }

    private static func bindings(of tree: Interface.Tree<String>, from list: String) -> [String] {
        switch tree {
        case .empty: []
        case .one(let name): ["let \(name) = \(list).first"]

        case .join(let left, let right):
            ["let \(list)0 = \(list).first", "let \(list)1 = \(list).rest"]
                + Self.bindings(of: left, from: "\(list)0")
                + Self.bindings(of: right, from: "\(list)1")
        }
    }

    private static func construction(of record: Algebra.Shape.Syntax.Record) -> String {
        "Product(\(record.fields.map { "\(Operation.Signature.label(.identifier($0.name))): \($0.binding)" }.joined(separator: ", ")))"
    }

    private static func assignment(of construction: String, form: Interface.Form) -> String {
        form == .concrete ? "self._product = .init(\(construction))" : "self.product = \(construction)"
    }

    private static func spelled(_ text: String) -> String {
        return text.hasPrefix("`") && text.hasSuffix("`") ? String(text.dropFirst().dropLast()) : text
    }

    private static func primary(
        of signature: Interface.Analysis,
        access: String,
        declared: Set<String>
    ) -> [DeclSyntax] {
        guard let run = signature.run else { return [] }
        let aliases =
            [("Primary", run.name), ("Request", "\(run.name).Input")]
            + ["Input", "Output", "Failure", "Application"].map { ($0, "\(run.name).\($0)") }
        return aliases.filter { !declared.contains($0.0) }.map { name, type in
            DeclSyntax(source: "\(access)typealias \(name) = \(type)")
        }
    }

    private static func model(
        of signature: Interface.Analysis,
        implementation: Algebra.Shape.Record,
        owner: String,
        access: String,
        sendable: Bool
    ) throws(Algebra.Shape.Failure) -> Model {
        let symbols = Dictionary(signature.symbols.map { ($0.case, $0) }, uniquingKeysWith: { first, _ in first })
        let children = Dictionary(signature.children.map { ($0.name.text, $0) }, uniquingKeysWith: { first, _ in first })
        let requirements = try implementation.fields.map { coordinate throws(Algebra.Shape.Failure) -> String in
            if let symbol = symbols[coordinate.name] {
                return "func \(coordinate.name)(_ input: \(symbol.parameter(owner: owner)))\(symbol.effects) -> \(symbol.output.trimmedDescription)"
            }
            guard let child = children[coordinate.name] else {
                throw Algebra.Shape.Failure("missing Swift representation for interface coordinate")
            }
            return "var \(coordinate.name): \(child.type(in: owner)) { get }"
        }
        return Self.model(requirements, access: access, sendable: sendable)
    }

    private static func model(_ requirements: [String], access: String, sendable: Bool) -> Model {
        let source = """
            \(access)protocol Model\(sendable ? ": Swift.Sendable" : "") {
            \(requirements.joined(separator: "\n"))
            }
            """
        let declaration = DeclSyntax(source: source)
        let analysis = Algebra.Shape.Syntax.Requirements(declaration.cast(ProtocolDeclSyntax.self))
        return Model(declaration: DeclSyntax(source: "@Product\n\(source)"), analysis: analysis)
    }

    private static func witnesses(
        of signature: Interface.Analysis,
        model: Model,
        form: Interface.Form,
        owner: String,
        access: String,
        sendable: Bool
    ) throws(Algebra.Shape.Failure) -> [DeclSyntax] {
        let stored = try Self.storage(
            of: signature,
            model: model,
            form: form,
            unlabelled: Set(signature.run.map { [$0.case] } ?? []),
            access: access
        )

        let calls = signature.symbols.flatMap { symbol -> [String] in
            let input = symbol.input(owner: owner)
            let name = symbol.isPrimary ? "callAsFunction" : symbol.signature.name.text
            let output = symbol.output.trimmedDescription
            let renamed = Self.renamed(symbol.signature.declaration, avoiding: ["self"])
            let direct = "\(symbol.prefix)\(owner).\(symbol.name).run(self, \(input)(\(renamed.construction)))"
            let forwarding = "\(symbol.prefix)\(owner).\(symbol.name).run(self, input)"
            return [
                """
                \(access)func \(name)\(renamed.declaration.signature.trimmedDescription) {
                    \(symbol.signature.isVoid ? direct : "return \(direct)")
                }
                """,
                """
                \(access)func \(name)(_ input: \(symbol.parameter(owner: owner)))\(symbol.effects) -> \(output) {
                    \(symbol.signature.isVoid ? forwarding : "return \(forwarding)")
                }
                """,
            ]
        }
        return (stored + calls).map(DeclSyntax.init(source:))
    }

    private static func storage(
        of signature: Interface.Analysis,
        model: Model,
        form: Interface.Form,
        unlabelled: Set<String>,
        access: String
    ) throws(Algebra.Shape.Failure) -> [String] {
        let parameters: String
        let construction: String
        do {
            let record = try model.analysis.storage()
            parameters = try model.analysis.storage(unlabelled: unlabelled).parameters
            construction = Self.construction(of: record)
        } catch {
            throw Algebra.Shape.Failure(String(describing: error))
        }
        let product =
            form == .concrete
            ? [
                "var _product: Ownership::Ownership.Box<Product>",
                """
                \(access)var product: Product {
                    _read { yield _product.value }
                    _modify { yield &_product.value }
                }
                """,
            ]
            : ["\(access)var product: Product"]
        let stored: [String] =
            product + [
                """
                \(access)init(_ product: Product) {
                    \(Self.assignment(of: "product", form: form))
                }
                """,
                """
                \(access)init(\(parameters)) {
                    \(Self.assignment(of: construction, form: form))
                }
                """,
            ]
        let children = signature.children.map {
            "\(access)var \($0.name.text): \($0.type(in: Self.owner)) { get { product.\($0.name.text) } set { product.\($0.name.text) = newValue } }"
        }

        return stored + children
    }

    private static func interpreter(
        of signature: Interface.Analysis,
        access: String
    ) -> DeclSyntax {
        DeclSyntax(
            source: """
                \(access)func callAsFunction(_ call: consuming Call) async throws {
                    \(signature.symbols.isEmpty && signature.children.isEmpty ? "" : "try await Call.run(self, call)")
                }
                """
        )
    }

    private static func call(
        of signature: Interface.Analysis,
        requests: Algebra.Shape.Record,
        form: Interface.Form,
        access: String
    ) -> [DeclSyntax] {
        let owner = signature.owner.trimmedDescription
        let isConcrete = form == .concrete
        let leaves = signature.symbols.enumerated().map { index, symbol in
            let bound = "\(owner).\(symbol.name).Application"
            return (symbol: symbol, parameter: isConcrete ? bound : "OperationApplication\(index)", bound: bound)
        }
        let childParameters = signature.children.enumerated().map { index, child in
            (child: child, parameter: isConcrete ? child.call(in: owner) : "ChildCall\(index)")
        }
        let payloads = leaves.map(\.parameter) + childParameters.map(\.parameter)
        let parameters = isConcrete ? [] : payloads
        let generic = parameters.isEmpty ? "" : "<" + parameters.map { "\($0): ~Copyable" }.joined(separator: ", ") + ">"
        let conformances =
            parameters.isEmpty
            ? "Swift.Hashable, Swift.Sendable, Operation::Operation.Coproduct, Operation::Operation.Sending"
            : "~Copyable, Operation::Operation.Coproduct, Operation::Operation.Sending"
        let constraints =
            isConcrete
            ? []
            : leaves.map { "\($0.parameter): Operation::Operation.Applying<\($0.symbol.input(owner: owner))>" }
                + childParameters.flatMap { ["\($0.parameter): Operation::Operation.Coproduct", "\($0.parameter).Owner == \($0.child.type(in: owner))"] }
        let requirements = constraints.isEmpty ? "" : "\nwhere " + constraints.joined(separator: ", ")
        let capabilities = parameters.isEmpty ? "" : "@_Structural\n"
        let cases = zip(requests.fields, payloads).map { "case \($0.name)(\($1))" }
        let constructors = leaves.map { leaf in
            let symbol = leaf.symbol
            let renamed = Self.renamed(symbol.signature.declaration, avoiding: ["self"])
            let used = Set(renamed.parameters.map { $0.name.text })
            var inputName = "_input"
            while used.contains(inputName) || used.contains("`" + inputName + "`") { inputName = "_" + inputName }
            var applicationName = "_application"
            while used.contains(applicationName) || used.contains("`" + applicationName + "`") { applicationName = "_" + applicationName }
            return """
                \(access)static func \(symbol.case)\(renamed.declaration.signature.parameterClause.trimmedDescription) -> Self {
                    let \(inputName): \(symbol.input(owner: owner)) = \(symbol.input(owner: owner))(\(renamed.construction))
                    let \(applicationName): \(leaf.parameter) = \(leaf.parameter)(\(inputName))
                    return Self.\(symbol.case)(\(applicationName))
                }

                \(access)static func \(symbol.case)(_ input: \(symbol.parameter(owner: owner))) -> Self {
                    let application: \(leaf.parameter) = \(leaf.parameter)(input)
                    return Self.\(symbol.case)(application)
                }
                """
        }
        var embeddingResult = "_Result"
        while owner.split(separator: ".").contains(Substring(embeddingResult)) || parameters.contains(embeddingResult) {
            embeddingResult = "_" + embeddingResult
        }
        func childEmbeddings(embedding: Bool) -> String {
            guard !isConcrete, !childParameters.isEmpty else { return "" }
            let preserving = (parameters + (embedding ? [embeddingResult] : [])).joined(separator: ",")
            let bindings = childParameters.map { entry in
                "(\(String(reflecting: entry.child.name.text)), \(String(reflecting: entry.parameter)), \(String(reflecting: entry.child.alias)))"
            }.joined(separator: ", ")
            return "@_Embeddings(preserving: \(String(reflecting: preserving)), \(bindings))"
        }
        let source = "Coproduct" + (parameters.isEmpty ? "" : "<" + parameters.joined(separator: ", ") + ">")
        let forwarding =
            leaves.count == 1 && !leaves[0].symbol.transfers && signature.children.isEmpty
            ? """
            \(access)subscript<Member>(dynamicMember keyPath: Swift.KeyPath<\(leaves[0].symbol.input(owner: owner)), Member>) -> Member
            \(isConcrete ? "" : "where \(leaves[0].parameter): Copyable "){
                switch self {
                case let .\(leaves[0].symbol.case)(application):
                    application.consume()[keyPath: keyPath]
                }
            }
            """
            : ""
        let arms =
            leaves.map { leaf -> String in
                """
                case let .\(leaf.symbol.case)(application):
                    \(leaf.symbol.signature.isVoid ? "" : "_ = ")\(leaf.symbol.prefix)\(owner).\(leaf.symbol.name).run(owner, application.consume())
                """
            }
            + childParameters.map { entry in
                """
                case let .\(entry.child.name.text)(child):
                    try await \(entry.parameter).run(owner.\(entry.child.name.text), child)
                """
            }
        let embedded = leaves.flatMap { leaf -> [String] in
            let symbol = leaf.symbol
            let renamed = Self.renamed(symbol.signature.declaration, avoiding: ["embed", "self"])
            let calls = [
                """
                \(access)func callAsFunction\(renamed.declaration.signature.parameterClause.trimmedDescription) -> \(embeddingResult) {
                    embed(.\(symbol.case)(\(symbol.input(owner: owner))(\(renamed.construction))))
                }
                """,
                """
                \(access)func callAsFunction(_ input: \(symbol.parameter(owner: owner))) -> \(embeddingResult) {
                    embed(.\(symbol.case)(input))
                }
                """,
            ]
            if symbol.isPrimary { return calls }
            return [
                """
                \(access)var \(symbol.case): \(symbol.name) { .init(embed: embed) }

                \(access)struct \(symbol.name) {
                    \(access)let embed: (consuming \(source)) -> \(embeddingResult)

                \(calls.joined(separator: "\n"))
                }
                """
            ]
        }
        func inner(_ access: String, _ result: String, _ embed: (String) -> String) -> String {
            guard isConcrete else { return "" }
            return childParameters.map { entry in
                let name = entry.child.name.text
                return "\(access)var \(name): \(entry.parameter).Embedding<\(result)> { .init { \(embed(name)) } }"
            }.joined(separator: "\n")
        }
        let embedding = DeclSyntax(
            source: """
                \(childEmbeddings(embedding: true))
                \(access)struct Embedding<\(embeddingResult): ~Copyable\(parameters.isEmpty ? "" : ", " + parameters.map { "\($0): ~Copyable" }.joined(separator: ", "))>\(requirements) {
                    \(access)let embed: (consuming \(source)) -> \(embeddingResult)
                    \(access)init(_ embed: @escaping (consuming \(source)) -> \(embeddingResult)) { self.embed = embed }
                    \(embedded.joined(separator: "\n"))
                    \(inner(access, embeddingResult) { name in "embed(.\(name)($0))" })
                }
                """
        )
        return [
            embedding,
            DeclSyntax(
                source: """
                    \(childEmbeddings(embedding: false))
                    \(capabilities)@Prisms
                    @Folds
                    @Cases
                    @Eliminator(consuming: true, asynchronous: true, throwing: true)
                    @dynamicMemberLookup
                    \(access)enum Coproduct\(generic): \(conformances)\(requirements) {
                    \(cases.joined(separator: "\n"))

                    \(constructors.joined(separator: "\n"))

                    \(forwarding)

                    \(inner("\(access)static ", "Self") { name in "Self.\(name)($0)" })

                        \(access)typealias Embedding<\(embeddingResult): ~Copyable> = \(owner).Embedding<\(embeddingResult)\(parameters.isEmpty ? "" : ", " + parameters.joined(separator: ", "))>
                        \(access)static func sending(_ send: @escaping (consuming Self) -> Swift::Void) -> Embedding<Swift::Void> { .init(send) }
                        \(access)typealias Owner = \(owner)

                        // Effects policy: running a Call is always `async throws`, the widest of its arms.
                        \(access)static func run(_ owner: \(owner), _ call: consuming Self) async throws {
                            \(arms.isEmpty ? "" : "switch consume call {\n\(arms.joined(separator: "\n"))\n}")
                        }
                    }
                    """
            ),
            DeclSyntax(
                source: parameters.isEmpty
                    ? "\(access)typealias Call = Coproduct"
                    : "\(access)typealias Call = Coproduct<\((leaves.map(\.bound) + childParameters.map { $0.child.call(in: owner) }).joined(separator: ", "))>"
            ),
        ]
    }
}
