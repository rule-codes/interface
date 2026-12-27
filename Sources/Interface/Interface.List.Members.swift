extension Interface.List {
    public protocol Members {
        associatedtype Parent: Interface.Structured
        associatedtype Children
    }
}

extension Interface.Empty: Interface.List.Members where Owner: Interface.Structured {
    public typealias Parent = Owner
    public typealias Children = Void
}

extension Interface.Cons: Interface.List.Members
where Head: Interface.Member, Tail: Interface.List.Members, Tail.Parent == Head.Owner {
    public typealias Parent = Head.Owner
    public typealias Children = Interface.Values<Head.Value, Tail.Children>
}

extension Interface.Join: Interface.List.Members
where Left: Interface.List.Members, Right: Interface.List.Members, Right.Parent == Left.Parent {
    public typealias Parent = Left.Parent
    public typealias Children = Interface.Values<Left.Children, Right.Children>
}
