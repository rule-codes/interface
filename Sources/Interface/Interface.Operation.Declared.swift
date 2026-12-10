public import Operation

extension Interface.Operation {
    public protocol Declared: Operation::Operation.Composed, SendableMetatype where Owner: Interface.Structured, Call == Owner.Call {
        associatedtype Function
        static var name: String { get }
        static func input(from call: consuming Call) -> Input?
    }
}
