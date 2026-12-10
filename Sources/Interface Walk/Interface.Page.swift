public import Interface

extension Interface {
    public protocol Page<Input> {
        associatedtype Input
        associatedtype Element

        var elements: [Element] { get }

        func next(after input: Input) -> Input?
    }
}
