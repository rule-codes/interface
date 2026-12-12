public import Operation
public import Optic

extension Interface.Operation {
    public protocol Declared:
        Operation::Operation.Composed,
        Operation::Operation.Named,
        Operation::Operation.Returning,
        SendableMetatype
    where Owner: Interface.Structured, Call == Owner.Call {
        associatedtype Function
    }
}

extension Interface.Operation.Declared {
    public static var application: Optic<Call, Call, Input, Input>.Prism.Sendable {
        .init(embed: { call($0) }, extract: { input(from: $0) })
    }
}
