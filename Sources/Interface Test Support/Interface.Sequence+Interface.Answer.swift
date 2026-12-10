public import Interface

extension Interface.Sequence: Interface.Answer where T: Interface.Structured {
    public typealias Root = T

    @inlinable
    public func answer<O: Interface.Operation.Synchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<T, O.Owner>
    ) throws(O.Failure) -> O.Output {
        try O.run(path.child(of: self()), input)
    }

    @inlinable
    public func answer<O: Interface.Operation.Asynchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<T, O.Owner>
    ) async throws(O.Failure) -> O.Output {
        try await O.run(path.child(of: self()), input)
    }
}
