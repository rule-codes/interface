import Interface_Macro_Plugin
import SwiftParser
import SwiftSyntax
import SwiftSyntaxMacroExpansion
import SwiftSyntaxMacros
import Testing

private func refusal(_ source: String) throws -> String? {
    let file = Parser.parse(source: source)
    let item = try #require(file.statements.first?.item)
    let declaration: any DeclGroupSyntax =
        try #require(item.asProtocol((any DeclGroupSyntax).self))
    let attribute = try #require(declaration.attributes.first?.as(AttributeSyntax.self))
    do throws(MacroExpansionErrorMessage) {
        _ = try Macro.expansion(of: attribute, providingMembersOf: declaration, conformingTo: [], in: BasicMacroExpansionContext())
        return nil
    } catch {
        return error.message
    }
}

private func box(_ requirements: String, _ form: String = "", members: String = "") -> String {
    "@Interface\(form) struct Box: Box.Interface { \(members)\n protocol Interface { \(requirements) } }"
}

@Suite
struct `Macro Tests` {
    @Test(arguments: ["call", "coproduct", "embed", "embedding", "model", "product", "structure", "cases", "prisms", "folds"])
    func `an operation named as a generated member is refused`(name: String) throws {
        let message = try #require(try refusal(box("func \(name)() -> Int")))
        #expect(message.contains("`\(name)()` has a name @Interface declares"))
    }

    @Test(arguments: ["application", "failure", "input", "output", "primary", "request"])
    func `beside callAsFunction an operation named as one of its aliases is refused`(name: String) throws {
        let message = try #require(try refusal(box("func \(name)() -> Int; func callAsFunction() -> Int")))
        #expect(message.contains("`\(name)()` has a name @Interface declares"))
    }

    @Test(arguments: ["cases", "folds", "prisms", "product"])
    func `a child named as a generated member is refused`(name: String) throws {
        let message = try #require(try refusal(box("var \(name): Kid { get }")))
        #expect(message.contains("`\(name)` is a name @Interface declares"))
    }

    @Test
    func `the direct form refuses an operation or a child named product`() throws {
        #expect(try refusal(box("func product() -> Int", "(.direct)"))?.contains("`product()` has a name") == true)
        #expect(try refusal(box("var product: Kid { get }", "(.direct)"))?.contains("`product` is a name") == true)
    }

    @Test(arguments: ["Call", "Coproduct", "Embedding", "Model", "Product", "Structure"])
    func `a type the struct declares under a generated name is refused`(name: String) throws {
        let message = try #require(try refusal(box("func get() -> Int", members: "struct \(name) {}")))
        #expect(message.contains("the struct declares `\(name)`"))
    }

    @Test(arguments: ["Call", "Function", "Model", "Product", "Returned", "Structure"])
    func `a type beside the struct under a generated name is refused`(name: String) throws {
        let message = try #require(try refusal(box("func list() -> [\(name)]")))
        #expect(message.contains("names `\(name)`, which @Interface declares"))
    }

    @Test
    func `the direct form refuses a type named Model beside the struct`() throws {
        #expect(try refusal(box("func get() -> Model", "(.direct)"))?.contains("names `Model`") == true)
    }

    @Test(arguments: ["String", "Swift.Int", "Kid?", "[Kid]", "() -> Kid"])
    func `a getter whose type is not an interface is refused`(type: String) throws {
        let message = try #require(try refusal(box("var kid: \(type) { get }")))
        #expect(message.contains("which is not an interface"))
    }

    @Test
    func `a sending result is refused outside the direct form`() throws {
        #expect(try refusal(box("func make() -> sending Ref"))?.contains("returns a `sending` value") == true)
        #expect(try refusal(box("func make() -> sending Ref", "(.direct)")) == nil)
    }

    @Test
    func `a reserved name written in backticks is refused`() throws {
        #expect(try refusal(box("func `Type`(_ x: Int) -> Int"))?.contains("a name Swift reserves") == true)
    }

    @Test(arguments: ["class Box {}", "enum Box {}", "actor Box {}", "protocol Box {}"])
    func `a declaration other than a struct is refused`(declaration: String) throws {
        #expect(try refusal("@Interface \(declaration)")?.contains("@Interface applies to a struct") == true)
    }

    @Test
    func `the protocol of another type is not the struct's own`() throws {
        let message = try refusal("@Interface struct Loud: Greeter.Interface { protocol Interface { func shout() -> Int } }")
        #expect(message?.contains("conformance to its own `Interface`") == true)
    }

    @Test
    func `a global actor on the struct is refused`() throws {
        let message = try refusal("@Interface @MainActor struct Box: Box.Interface { protocol Interface { func get() -> Int } }")
        #expect(message?.contains("under `@MainActor`") == true)
    }

    @Test
    func `the form is written out as a case of the form`() throws {
        #expect(try refusal(box("func get() -> Int", "(Config.direct)"))?.contains("`Config.direct` is none of them") == true)
        #expect(try refusal(box("func get() -> Int", "(Interface.Form.direct)")) == nil)
    }
}
