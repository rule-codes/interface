@attached(member, names: arbitrary)
@attached(extension, conformances: Interface.Structured, Interface.Primary)
/// Derive the implementation product of a signature, its initializers and one method per operation.
/// In the form `.reified`, the default, also the operation symbols and the call coproduct; input capabilities
/// are forwarded to the operation derivation. In the form `.direct` a closure takes the declared parameters.
public macro Interface(_ form: Interface.Form = .reified, inputConformances: [String] = [], inputAttributes: String...) =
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
