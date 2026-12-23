import Interface

@Interface
struct Waiter: Waiter.Interface {
    protocol Interface {
        func wait(_ x: Int) async -> Int
    }
}
