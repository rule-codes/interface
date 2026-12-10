import Interface

@Interface
struct Greeting: Greeting.`Protocol` {
    struct Name: Hashable {}
    struct Message: Hashable {}

    protocol `Protocol` {
        func greet(_ name: Name) -> Message
    }
}

enum Counter {
    struct Limit: Hashable {}
}

let application: Greeting.Greet.Application = .init(Counter.Limit())

extension Greeting.Greet.Input: Hashable, Sendable {}
