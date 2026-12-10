import Interface

@Interface
struct Mutation: Mutation.`Protocol` {
    protocol `Protocol` {
        func mutate(_ value: inout Int)
    }
}

extension Mutation.Mutate.Input: Hashable, Sendable {}
