extension Interface.List {
    public protocol Operations {
        associatedtype Owner: Interface.Structured
        associatedtype Functions
    }
}

extension Interface.Empty: Interface.List.Operations where Owner: Interface.Structured {
    public typealias Functions = Void
}

extension Interface.Cons: Interface.List.Operations
where Head: Interface.Operation.Declared, Tail: Interface.List.Operations, Tail.Owner == Head.Owner {
    public typealias Owner = Head.Owner
    public typealias Functions = Interface.Values<Head.Function, Tail.Functions>
}

extension Interface.Join: Interface.List.Operations
where Left: Interface.List.Operations, Right: Interface.List.Operations, Right.Owner == Left.Owner {
    public typealias Owner = Left.Owner
    public typealias Functions = Interface.Values<Left.Functions, Right.Functions>
}
