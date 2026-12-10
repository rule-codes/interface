import Interface

@Interface
struct Greeting {
    protocol `Protocol` {
        func greet(_ name: String) -> String
    }
}

extension Greeting.Greet.Input: Hashable, Sendable {}
