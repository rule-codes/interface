extension Interface {
    public protocol Table {
        associatedtype Owner
        associatedtype Operations: Interface.List.Operations where Operations.Owner == Owner
        associatedtype Members: Interface.List.Members where Members.Parent == Owner
        associatedtype Offered: Interface.Table = Self where Offered.Owner == Owner
    }
}
