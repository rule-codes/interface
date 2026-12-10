import Either
import Interface

@Interface
struct Greeting: Greeting.`Protocol` {
    struct Name: Hashable {}
    struct Message: Hashable {}
    enum Failure: Swift::Error {}

    protocol `Protocol` {
        func greet(_ name: Name) throws(Failure) -> Message
    }
}

enum Counter {
    struct Value: Hashable {}
}

let result: Either<Greeting.Greet.Failure, Greeting.Greet.Output> =
    .right(Counter.Value())

extension Greeting.Greet.Input: Hashable, Sendable {}
