import Interface

struct Token: ~Copyable {}

@Interface
struct Reader: Reader.`Protocol` {
    protocol `Protocol` {
        func peek(_ token: borrowing Token) -> Int
    }
}
