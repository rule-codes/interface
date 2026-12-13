public import Interface
public import Synchronization

extension Interface {

    public final class Recording<Args: Sendable>: Sendable {
        // swift-linter:disable:next lock without reason
        // REASON: witness closures record synchronously, on any thread, outside any actor.
        @usableFromInline
        internal let _calls: Mutex<[Args]>

        @inlinable
        public init() {
            self._calls = Mutex([])
        }
    }
}

extension Interface.Recording {

    @inlinable
    public var calls: [Args] {
        _calls.withLock { $0 }
    }

    @inlinable
    public func record(_ args: Args) {
        _calls.withLock { $0.append(args) }
    }

    @inlinable
    public func reset() {
        _calls.withLock { $0.removeAll() }
    }

    @inlinable
    public var count: Int {
        _calls.withLock { $0.count }
    }

    @inlinable
    public var isEmpty: Bool {
        _calls.withLock { $0.isEmpty }
    }

    @inlinable
    public var last: Args? {
        _calls.withLock { $0.last }
    }

    @inlinable
    public var first: Args? {
        _calls.withLock { $0.first }
    }
}
