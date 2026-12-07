import Interface

struct View: ~Escapable {}

@Interface
struct Reader: Reader.`Protocol` {
    protocol `Protocol` {
        func look(_ view: borrowing View) -> Int
    }
}
