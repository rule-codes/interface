public import Either
public import Interface
public import Operation

extension Interface.Structured {
    public func walk<O: Interface.Operation.Asynchronous>(
        _ operation: O.Type,
        from first: O.Output.Input,
        limit: Interface.Walk.Limit
    ) async throws(Either<O.Failure, Interface.Walk.Error>) -> [O.Output.Element]
    where
        O.Owner == Self,
        O.Output: Interface.Page,
        O.Input: Operation::Operation.Unary,
        O.Input.Field == O.Output.Input,
        O.Output.Input: Hashable
    {
        var elements: [O.Output.Element] = []
        var asked: Set<O.Output.Input> = []
        var current: O.Output.Input? = first
        var pages: UInt = 0

        while let request = current {
            guard pages < limit.pages else { throw .right(.pages) }
            guard asked.insert(request).inserted else { throw .right(.cycle) }

            let page: O.Output
            do throws(O.Failure) {
                page = try await O.run(self, O.Input(request))
            } catch {
                throw .left(error)
            }
            pages += 1

            elements += page.elements
            guard UInt(elements.count) <= limit.items else { throw .right(.items) }

            current = page.next(after: request)
        }

        return elements
    }
}
