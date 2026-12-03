@attached(member, names: arbitrary)
@attached(extension, conformances: Interface.Structured, Interface.Primary)
/// Compose operations, their implementation product, and their call coproduct.
/// Input capabilities are explicitly forwarded to the operation derivation.
public macro Interface(inputConformances: [String] = [], inputAttributes: String...) =
    #externalMacro(
        module: "Interface_Macro_Plugin",
        type: "Macro"
    )

/// Compiler-facing hook for canonical child injections and their postcomposition.
/// Interface supplies the descriptors; domain declarations need only @Interface.
@attached(extension, names: arbitrary)
public macro _Embeddings(preserving: String, _ children: (String, String, String)...) =
    #externalMacro(
        module: "Interface_Macro_Plugin",
        type: "Embeddings"
    )

public enum Interface {}
