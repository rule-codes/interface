import Interface

@Interface(.direct)
struct Counter: Counter.`Protocol` {
    protocol `Protocol` {
        func add(_ value: Int) -> Int
    }
}

func prove() {
    _ = Counter.Call.self
    _ = Counter.Add.self
}
