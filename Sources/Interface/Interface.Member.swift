public import Optic

extension Interface {
    public protocol Member: SendableMetatype {
        associatedtype Owner: Interface.Structured
        associatedtype Value: Interface.Structured
        static var name: String { get }
        static var value: Optic<Owner, Owner, Value, Value>.Lens.Sendable { get }
        static var calls: Optic<Owner.Call, Owner.Call, Value.Call, Value.Call>.Prism.Sendable { get }
    }
}
