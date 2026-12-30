public import Source

extension Interface.Unimplemented {
    public struct Answer<Root: Interface.Structured>: Sendable {
        public let location: Source.Location

        private let report: @Sendable (Interface.Unimplemented.Error) -> Void

        public init(
            fileID: Swift::String = #fileID,
            filePath: Path = #filePath,
            line: Text.Line.Number = #line,
            column: Text.Line.Column = #column,
            report: @escaping @Sendable (Interface.Unimplemented.Error) -> Void
        ) {
            self.location = Source.Location(fileID: fileID, filePath: filePath, line: line, column: column)
            self.report = report
        }
    }
}

extension Interface.Structured
where
    Structure.Operations: Interface.Answered.Operations,
    Structure.Members: Interface.Answered.Members
{
    public init(answering answer: Interface.Unimplemented.Answer<Self>) {
        self.init(answering: answer, at: .root)
    }
}

extension Interface.Unimplemented.Answer: Interface.Answer {
    public func answer<O: Interface.Operation.Synchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) throws(O.Failure) -> O.Output {
        try fallback(O.Output.self, O.Failure.self, interface: O.Owner.self, operation: O.name)
    }

    public func answer<O: Interface.Operation.Asynchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) async throws(O.Failure) -> O.Output {
        try fallback(O.Output.self, O.Failure.self, interface: O.Owner.self, operation: O.name)
    }

    #if hasFeature(Embedded)
        private func fallback<Output: ~Copyable, Failure: Swift.Error, Owner>(
            _ output: Output.Type,
            _ failure: Failure.Type,
            interface: Owner.Type,
            operation: Swift::String
        ) throws(Failure) -> Output {
            let error = Interface.Unimplemented.Error(interface: "Interface", operation: operation, location: location)
            report(error)
            // swift-linter:disable:next fatal error outside tests
            // REASON: Embedded Swift has no cast that finds an empty value or a failure that carries the error, so there is nothing to return or throw.
            fatalError("this operation is not implemented")
        }
    #else
        private func fallback<Output: ~Copyable, Failure: Swift.Error, Owner>(
            _ output: Output.Type,
            _ failure: Failure.Type,
            interface: Owner.Type,
            operation: Swift::String
        ) throws(Failure) -> Output {
            let error = Interface.Unimplemented.Error(
                interface: Swift::String(describing: Owner.self),
                operation: operation,
                location: location
            )
            report(error)
            if let empty = Self.empty(Output.self) {
                return empty
            }
            if let carried = (Failure.self as? any Interface.Unimplemented.Carrier.Type)?.unimplemented(error) as? Failure {
                throw carried
            }
            if let thrown = error as? Failure {
                throw thrown
            }
            // swift-linter:disable:next fatal error outside tests
            // REASON: the output has no empty value and the failure cannot carry the error, so there is nothing to return or throw.
            fatalError("\(error): its output has no empty value and its failure cannot carry the error")
        }

        private static func empty<Output: ~Copyable>(_ output: Output.Type) -> Output? {
            // SAFETY: a metatype has one representation whatever its type's copyability; Swift cannot yet cast the
            // metatype of a type that may be noncopyable, so it is read as `Any.Type`, which only the check below reads.
            let type = unsafe unsafeBitCast(Output.self, to: Any.Type.self)
            let empty = type as? any Interface.Unimplemented.Empty.Type
            guard type == Void.self || empty != nil else { return nil }
            return withUnsafeTemporaryAllocation(of: Output.self, capacity: 1) { buffer in
                // SAFETY: `empty` initializes the one element when it is given; `Void` has no bytes to initialize.
                let base = unsafe buffer.baseAddress.unsafelyUnwrapped
                unsafe empty?.initialize(UnsafeMutableRawPointer(base))
                return unsafe base.move()
            }
        }
    #endif
}
