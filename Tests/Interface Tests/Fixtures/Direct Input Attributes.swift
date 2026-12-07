import Interface

@Interface(.direct, inputAttributes: "@Finite")
struct Counter: Counter.`Protocol` {
    protocol `Protocol` {
        func bump(_ value: inout Int)
    }
}
