public import Interface

extension Interface {
    public struct Dry<Root: Interface.Structured & Sendable>: Sendable {
        @usableFromInline
        internal let live: Root

        @usableFromInline
        internal let standIn: Root

        @usableFromInline
        internal let performs: @Sendable (borrowing Root.Call) -> Bool

        @inlinable
        public init(
            _ live: Root,
            instead standIn: Root,
            performs: @escaping @Sendable (borrowing Root.Call) -> Bool
        ) {
            self.live = live
            self.standIn = standIn
            self.performs = performs
        }
    }
}

extension Interface.Dry: Interface.Answer {
    @inlinable
    public func answer<O: Interface.Operation.Synchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) throws(O.Failure) -> O.Output {
        try O.run(path.child(of: performs(path.call(O.self, input)) ? live : standIn), input)
    }

    @inlinable
    public func answer<O: Interface.Operation.Asynchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) async throws(O.Failure) -> O.Output {
        try await O.run(path.child(of: performs(path.call(O.self, input)) ? live : standIn), input)
    }
}
