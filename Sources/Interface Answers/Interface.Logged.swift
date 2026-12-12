public import Interface

extension Interface {
    public struct Logged<Root: Interface.Structured & Sendable>: Sendable {
        @usableFromInline
        internal let base: Root

        @usableFromInline
        internal let log: @Sendable (Entry) -> Void

        @inlinable
        public init(_ base: Root, log: @escaping @Sendable (Entry) -> Void) {
            self.base = base
            self.log = log
        }
    }
}

extension Interface.Logged: Interface.Answer {
    @inlinable
    public func answer<O: Interface.Operation.Synchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) throws(O.Failure) -> O.Output {
        log(Entry(interface: path.names, operation: O.name, event: .called))
        do throws(O.Failure) {
            let output = try O.run(path.child(of: base), input)
            log(Entry(interface: path.names, operation: O.name, event: .returned))
            return output
        } catch {
            log(Entry(interface: path.names, operation: O.name, event: .threw(error)))
            throw error
        }
    }

    @inlinable
    public func answer<O: Interface.Operation.Asynchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) async throws(O.Failure) -> O.Output {
        log(Entry(interface: path.names, operation: O.name, event: .called))
        do throws(O.Failure) {
            let output = try await O.run(path.child(of: base), input)
            log(Entry(interface: path.names, operation: O.name, event: .returned))
            return output
        } catch {
            log(Entry(interface: path.names, operation: O.name, event: .threw(error)))
            throw error
        }
    }
}
