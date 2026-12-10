public import Interface

extension Interface {
    public struct Recorded<Root: Interface.Structured & Sendable>: Sendable where Root.Call: Copyable & Sendable {
        @usableFromInline
        internal let base: Root

        @usableFromInline
        internal let recording: Interface.Recording<Root.Call>

        @inlinable
        public init(_ base: Root, in recording: Interface.Recording<Root.Call>) {
            self.base = base
            self.recording = recording
        }
    }
}

extension Interface.Recorded: Interface.Answer {
    @inlinable
    public func answer<O: Interface.Operation.Synchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) throws(O.Failure) -> O.Output {
        recording.record(path.call(O.self, input))
        return try O.run(path.child(of: base), input)
    }

    @inlinable
    public func answer<O: Interface.Operation.Asynchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) async throws(O.Failure) -> O.Output {
        recording.record(path.call(O.self, input))
        return try await O.run(path.child(of: base), input)
    }
}
