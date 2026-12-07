import Interface

@Interface
struct Reader: Reader.`Protocol` {
    protocol `Protocol` {
        func sum(_ bytes: borrowing Swift.Span<UInt8>) -> Int
    }
}
