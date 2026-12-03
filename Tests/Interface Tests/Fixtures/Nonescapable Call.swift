import Interface

@Interface
struct Scoped: Scoped.`Protocol` {
    struct Token: ~Escapable {}

    protocol `Protocol` {
        func inspect(_ token: consuming Token)
    }
}

func prove() {
    _ = Scoped.Call.inspect(.init())
}

// Capabilities are declared using Swift protocols at the point of use.
extension Scoped.Inspect.Input: Sendable {}
