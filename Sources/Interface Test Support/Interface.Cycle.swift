public import Interface
public import Synchronization

extension Interface {

    public final class Cycle<T: Sendable>: Sendable {
        @usableFromInline
        internal let values: [T]

        @usableFromInline
        internal let _index: Atomic<UInt>

        @inlinable
        public init(_ values: [T]) {
            precondition(!values.isEmpty, "Interface.Cycle requires at least one value")
            self.values = values
            self._index = Atomic(0)
        }
    }
}

extension Interface.Cycle {

    @inlinable
    public func callAsFunction() -> T {
        let ticket = _index.wrappingAdd(1, ordering: .relaxed).oldValue
        return values[Int(ticket % UInt(values.count))]
    }
}
