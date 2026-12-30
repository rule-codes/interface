public import Operation

extension Interface {
    public struct Forward<Root: Interface.Structured & Sendable>: Sendable {
        public let base: Root

        @inlinable
        public init(_ base: Root) {
            self.base = base
        }
    }
}

extension Interface.Forward: Interface.Answer {
    @inlinable
    public func answer<O: Interface.Operation.Synchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) throws(O.Failure) -> O.Output {
        try O.run(path.child(of: base), input)
    }

    @inlinable
    public func answer<O: Interface.Operation.Asynchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) async throws(O.Failure) -> O.Output {
        try await O.run(path.child(of: base), input)
    }
}

extension Interface.Forward: Swift.Equatable where Root: Swift.Equatable {}
extension Interface.Forward: Swift.Hashable where Root: Swift.Hashable {}
