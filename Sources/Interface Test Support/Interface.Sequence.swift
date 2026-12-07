public import Interface
public import Synchronization

extension Interface {

    public final class Sequence<T: Sendable>: Sendable {
        @usableFromInline
        internal let values: [T]

        @usableFromInline
        internal let _index: Mutex<Int>

        @inlinable
        public init(_ values: [T]) {
            precondition(!values.isEmpty, "Interface.Sequence requires at least one value")
            self.values = values
            self._index = Mutex(0)
        }
    }
}

extension Interface.Sequence {

    @inlinable
    public func callAsFunction() -> T {
        let i = _index.withLock { index -> Int in
            let current = index
            let next = values.index(after: current)
            if next < values.endIndex { index = next }
            return current
        }
        return values[i]
    }
}
