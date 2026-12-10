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

extension Scoped.Inspect.Input: Sendable {}
