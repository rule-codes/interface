public import Operation

extension Interface {
    public protocol Primary {
        associatedtype Primary: Operation::Operation.Composed where Primary.Owner == Self
    }
}
