public import Interface
public import Synchronization

extension Interface {

    public final class Cycle<T: Sendable>: Sendable {
        @usableFromInline
        internal let first: T

        @usableFromInline
        internal let rest: [T]

        @usableFromInline
        internal let _index: Atomic<UInt>

        @inlinable
        public init(_ first: T, _ rest: T...) {
            self.first = first
            self.rest = rest
            self._index = Atomic(0)
        }
    }
}

extension Interface.Cycle {

    @inlinable
    public func callAsFunction() -> T {
        let ticket = _index.wrappingAdd(1, ordering: .relaxed).oldValue
        let position = Int(ticket % (UInt(rest.count) + 1))
        return position > 0 ? rest[position - 1] : first
    }
}
