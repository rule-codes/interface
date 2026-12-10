import Algebra_Shape_Macro_Support
import Operation_Syntax
import Product_Syntax
import SwiftParser
import SwiftSyntax
import Testing

@testable import Interface_Macro_Plugin

@Test
func `an interface reads its operations as symbols and its getters as children`() throws {
    let source = Parser.parse(
        source: """
            protocol `Protocol` {
                associatedtype Greeting: Greeting.`Protocol`
                var greeting: Greeting { get }
                func transform(_ values: [Input]) throws(Failure) -> Result<Output, Failure>
                func combine(_ input: borrowing Input, with output: consuming Output)
            }
            """
    )
    let declaration = try #require(
        source.statements.first?.item.as(ProtocolDeclSyntax.self)
    )
    let signature = Interface.Analysis(
        declaration: declaration,
        owner: TypeSyntax(IdentifierTypeSyntax(name: .identifier("Domain")))
    )
    let transform = try #require(signature.symbols.first)
    let combine = try #require(signature.symbols.last)

    #expect(signature.diagnostics.isEmpty)
    #expect(signature.symbols.map(\.name) == ["Transform", "Combine"])
    #expect(signature.product.functionCoordinates.map(\.name.text) == ["transform", "combine"])
    #expect(transform.inputs.map(\.type.trimmedDescription) == ["[Domain.Input]"])
    #expect(transform.output.trimmedDescription == "Result<Domain.Output, Domain.Failure>")
    #expect(transform.failure.trimmedDescription == "Domain.Failure")
    #expect(combine.inputs.map(\.type.trimmedDescription) == ["Domain.Input", "Domain.Output"])
    #expect(combine.construction == "copy input, with: output")
    #expect(combine.transfers)
    #expect(combine.parameter(owner: "Domain") == "consuming Domain.Combine.Input")
    #expect(signature.children.map(\.name.text) == ["greeting"])
    #expect(signature.children.map(\.domain.trimmedDescription) == ["Greeting"])
}

@Test
func `interface analysis is independent of installed macro attributes`() throws {
    let source = Parser.parse(
        source: """
            protocol `Protocol` {
                func greet(_ name: String) -> String
            }
            """
    )
    let declaration = try #require(
        source.statements.first?.item.as(ProtocolDeclSyntax.self)
    )
    let signature = Interface.Analysis(
        declaration: declaration,
        owner: TypeSyntax(IdentifierTypeSyntax(name: .identifier("Domain")))
    )

    #expect(signature.diagnostics.isEmpty)
}

@Test
func `an operation's documentation is its requirement's comment without the markers`() throws {
    let source = Parser.parse(
        source: """
            protocol Interface {
                /// Counts the items with a name.
                func count(of name: String) async -> Int

                /// Adds an item.
                ///
                /// The item is new.
                func add(_ item: String) async

                /** The names in stock,
                 in order. */
                func names() -> [String]

                func `is open`() -> Bool
            }
            """
    )
    let declaration = try #require(source.statements.first?.item.as(ProtocolDeclSyntax.self))
    let signature = Interface.Analysis(
        declaration: declaration,
        owner: TypeSyntax(IdentifierTypeSyntax(name: .identifier("Stock")))
    )
    let derived = Interface.Derivation.members(of: signature).map(\.description).joined(separator: "\n")
    let documentation = derived.split(separator: "\n").filter { $0.contains("static var documentation") }
        .map { $0.drop { $0 == " " } }
    let names = derived.split(separator: "\n").filter { $0.contains("static var name: Swift.String") }
        .map { $0.drop { $0 == " " } }

    #expect(
        documentation == [
            #"static var documentation: Swift.String { "Counts the items with a name." }"#,
            #"static var documentation: Swift.String { "Adds an item.\n\nThe item is new." }"#,
            #"static var documentation: Swift.String { "The names in stock,\nin order." }"#,
            #"static var documentation: Swift.String { "" }"#,
        ]
    )
    #expect(names.last == #"static var name: Swift.String { "is open" }"#)
}
