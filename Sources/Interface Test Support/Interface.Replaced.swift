public import Interface

extension Interface {
    public struct Replaced<Root: Interface.Structured & Sendable>: Sendable {
        private let base: Root

        private let body: any Sendable

        public init<O: Interface.Operation.Asynchronous>(
            _ base: Root,
            _ operation: O.Type,
            with body: @escaping @Sendable (O.Input) async throws(O.Failure) -> O.Output
        ) where O.Owner == Root {
            self.base = base
            self.body = Asynchronous<O>(run: body)
        }

        public init<O: Interface.Operation.Synchronous>(
            _ base: Root,
            _ operation: O.Type,
            with body: @escaping @Sendable (O.Input) throws(O.Failure) -> O.Output
        ) where O.Owner == Root {
            self.base = base
            self.body = Synchronous<O>(run: body)
        }
    }
}

extension Interface.Replaced {
    private struct Asynchronous<O: Interface.Operation.Asynchronous>: Sendable {
        let run: @Sendable (O.Input) async throws(O.Failure) -> O.Output
    }

    private struct Synchronous<O: Interface.Operation.Synchronous>: Sendable {
        let run: @Sendable (O.Input) throws(O.Failure) -> O.Output
    }
}

extension Interface.Replaced: Interface.Answer {
    public func answer<O: Interface.Operation.Synchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) throws(O.Failure) -> O.Output {
        guard let own = body as? Synchronous<O> else { return try O.run(path.child(of: base), input) }
        return try own.run(input)
    }

    public func answer<O: Interface.Operation.Asynchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) async throws(O.Failure) -> O.Output {
        guard let own = body as? Asynchronous<O> else { return try await O.run(path.child(of: base), input) }
        return try await own.run(input)
    }
}
