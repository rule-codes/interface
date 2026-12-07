import Interface

@Interface(.direct)
struct Counter: Counter.`Protocol` {
    protocol `Protocol` {
        func bump(_ value: inout Int)
    }
}

@Interface
struct Desk: Desk.`Protocol` {
    protocol `Protocol` {
        var counter: Counter { get }
    }
}
