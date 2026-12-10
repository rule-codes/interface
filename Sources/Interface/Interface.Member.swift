extension Interface {
    public protocol Member: SendableMetatype {
        associatedtype Owner: Interface.Structured
        associatedtype Value: Interface.Structured
        static var name: String { get }
        static var path: WritableKeyPath<Owner, Value> { get }
        static func call(_ call: consuming Value.Call) -> Owner.Call
        static func call(from call: consuming Owner.Call) -> Value.Call?
    }
}
