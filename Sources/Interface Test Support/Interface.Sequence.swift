public import Interface
public import Synchronization

extension Interface {

    public final class Sequence<T: Sendable>: Sendable {
        @usableFromInline
        internal let values: [T]

        @usableFromInline
        internal let _index: Atomic<Int>

        @inlinable
        public init(_ values: [T]) {
            precondition(!values.isEmpty, "Interface.Sequence requires at least one value")
            self.values = values
            self._index = Atomic(0)
        }
    }
}

extension Interface.Sequence {

    @inlinable
    public func callAsFunction() -> T {
        let last = values.index(before: values.endIndex)
        var current = _index.load(ordering: .relaxed)
        while current < last {
            let (exchanged, original) = _index.compareExchange(
                expected: current,
                desired: current + 1,
                ordering: .relaxed
            )
            if exchanged { break }
            current = original
        }
        return values[current]
    }
}
