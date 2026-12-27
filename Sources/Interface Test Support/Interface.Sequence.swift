public import Interface
public import Synchronization

extension Interface {

    public final class Sequence<T: Sendable>: Sendable {
        @usableFromInline
        internal let first: T

        @usableFromInline
        internal let rest: [T]

        @usableFromInline
        internal let _index: Atomic<Int>

        @inlinable
        public init(_ first: T, _ rest: T...) {
            self.first = first
            self.rest = rest
            self._index = Atomic(0)
        }
    }
}

extension Interface.Sequence {

    @inlinable
    public func callAsFunction() -> T {
        var current = _index.load(ordering: .relaxed)
        while current < rest.count {
            let (exchanged, original) = _index.compareExchange(
                expected: current,
                desired: current + 1,
                ordering: .relaxed
            )
            if exchanged { break }
            current = original
        }
        return current > 0 ? rest[current - 1] : first
    }
}
