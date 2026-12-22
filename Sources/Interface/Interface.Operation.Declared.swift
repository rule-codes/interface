public import Operation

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
