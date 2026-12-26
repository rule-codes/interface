extension Interface {
    public enum Offer<Operations: Interface.List.Operations, Members: Interface.List.Members>: Interface.Table
    where Members.Parent == Operations.Owner {
    }
}

extension Interface.Offer {
    public typealias Owner = Operations.Owner
}
