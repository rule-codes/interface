import SwiftCompilerPlugin
import SwiftSyntaxMacros

@main
struct Plugin: CompilerPlugin {
    // swiftlint:disable:next no_any_protocol_existential
    let providingMacros: [any SwiftSyntaxMacros.Macro.Type] = [Macro.self, Embeddings.self]
}
