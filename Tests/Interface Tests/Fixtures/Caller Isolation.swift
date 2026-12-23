import Interface

@Interface
struct Counter: Counter.Interface {
    protocol Interface {
        func touch(_ x: Int) -> Int
    }
}

@Interface
struct Parent: Parent.Interface {
    protocol Interface {
        var counter: Counter { get }
    }
}

@Interface(.direct)
struct Later: Later.Interface {
    protocol Interface {
        func wait(_ x: Int) async -> Int
    }
}
