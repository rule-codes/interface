extension Interface {
    public protocol Answer<Root>: Sendable {
        associatedtype Root: Interface.Structured

        func answer<O: Interface.Operation.Synchronous>(
            _ operation: O.Type,
            _ input: O.Input,
            at path: Interface.Path<Root, O.Owner>
        ) throws(O.Failure) -> O.Output

        func answer<O: Interface.Operation.Asynchronous>(
            _ operation: O.Type,
            _ input: O.Input,
            at path: Interface.Path<Root, O.Owner>
        ) async throws(O.Failure) -> O.Output
    }
}
