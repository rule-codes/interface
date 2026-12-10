@attached(member, names: arbitrary)
@attached(extension, conformances: Interface.Structured, Interface.Primary)
public macro Interface(_ form: Interface.Form = .reified, inputConformances: [String] = [], inputAttributes: String...) =
    #externalMacro(
        module: "Interface_Macro_Plugin",
        type: "Macro"
    )

@attached(extension, names: arbitrary)
public macro _Embeddings(preserving: String, _ children: (String, String, String)...) =
    #externalMacro(
        module: "Interface_Macro_Plugin",
        type: "Embeddings"
    )

public enum Interface {}
