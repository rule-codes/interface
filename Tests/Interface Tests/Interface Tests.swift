public import Interface
import Testing

private enum Greeter {
    protocol Interface {}
}

@Interface
private struct Loud: Greeter.Interface, Loud.Interface {
    fileprivate protocol Interface {
        func shout() -> Int
    }
}

private struct Client {
    var value: Int
}

private struct Request {
    var value: Int
}

private struct Money {
    var value: Int
    func total(_ other: Money) -> Int { value + other.value }
}

@Interface
private struct Product: Product.Interface {
    fileprivate protocol Interface {
        func get(_ x: Int) -> Int
        func put()
        func list(_ client: Client) -> Request
    }
}

@Interface
private struct Get: Get.Interface {
    fileprivate protocol Interface {
        func get(_ x: Int) -> Int
    }
}

@Interface
private struct Owner: Owner.Interface {
    fileprivate protocol Interface {
        func get(_ x: Int) -> Int
    }
}

@Interface
private struct Value: Value.Interface {
    fileprivate protocol Interface {
        func k() -> Int
    }
}

@Interface
private struct Journal: Journal.Interface {
    fileprivate protocol Interface {
        func k() -> Int
    }
}

@Interface
private struct Book: Book.Interface {
    fileprivate protocol Interface {
        var kid: Value { get }
        var Journal: Journal { get }
    }
}

@Interface
private struct Failing: Failing.Interface {
    fileprivate enum Failure: Swift.Error {
        case a
    }

    fileprivate protocol Interface {
        func callAsFunction() throws(Failure) -> Int
    }
}

@Interface(.direct)
private struct Adder: Adder.Interface {
    fileprivate protocol Interface {
        func total(_ product: Money) -> Int
    }
}

@Interface
private struct Words: Words.Interface {
    fileprivate protocol Interface {
        func URL() -> Int
        func get(_ self: Int) -> Int
        func put(_ embed: Int) -> Int
        func wrap(_ Words: Int) -> Int
        func pause(_ await: Int) -> Int
        func keep(_ consume: Int, _ copy: Int)
        func `default`(_ x: Int) -> Int
        var `repeat`: Value { get }
        func each(`for`: Int)
        func opt(_ x: Int!) -> Int!
        func stop() throws(Never)
        func later() async throws(Never) -> Int
    }
}

public struct Note: ~Copyable, Sendable {}

@Interface
public struct Shelf: Shelf.Interface {
    public protocol Interface {
        func take(_ x: Int) -> Note?
        func count() -> Int
    }
}

@Suite
struct `Interface Tests` {
    @Test
    func `an interface is derived for itself when it also conforms to another type's protocol`() {
        #expect(Loud(shout: { _ in 1 }).shout() == 1)
    }

    @Test
    func `a struct and its types may have names that @Interface uses elsewhere`() {
        let product = Product(get: { $0.x }, put: { _ in }, list: { Request(value: $0.client.value) })
        #expect(product.get(3) == 3)
        #expect(product.list(Client(value: 4)).value == 4)
        #expect(Get(get: { $0.x }).get(5) == 5)
        #expect(Owner(get: { $0.x }).get(6) == 6)
    }

    @Test
    func `a child may be named as a member of the table or as its own property`() {
        let book = Book(kid: Value(k: { _ in 1 }), Journal: Journal(k: { _ in 2 }))
        #expect(book.kid.k() == 1)
        #expect(book.Journal.k() == 2)
    }

    @Test
    func `a failure the struct declares is the operation's failure`() {
        #expect(throws: Failing.Failure.a) { try Failing { _ throws(Failing.Failure) in throw .a }() }
    }

    @Test
    func `a parameter named product does not hide the closures`() {
        let adder = Adder { $0.value * 10 }
        #expect(adder.total(Money(value: 2)) == 20)
    }

    @Test
    func `parameters named as members and keywords are forwarded`() async {
        let words = Words(
            uRL: { _ in 1 },
            get: { $0.`self` },
            put: { $0.embed },
            wrap: { $0.Words },
            pause: { $0.await },
            keep: { _ in },
            default: { $0.x },
            each: { _ in },
            opt: { $0.x },
            stop: { _ in },
            later: { _ in 9 },
            repeat: Value(k: { _ in 3 })
        )
        #expect(words.URL() == 1)
        #expect(Words.URL.name == "URL")
        #expect(words.get(2) == 2)
        #expect(words.put(3) == 3)
        #expect(words.wrap(4) == 4)
        #expect(words.pause(5) == 5)
        #expect(words.default(6) == 6)
        #expect(words.repeat.k() == 3)
        #expect(words.opt(7) == 7)
        words.stop()
        #expect(await words.later() == 9)
    }

    @Test
    func `a public struct with an unmarked protocol has public members`() {
        #expect(Shelf(take: { _ in nil }, count: { _ in 1 }).count() == 1)
    }

    #if !hasFeature(Embedded)
        @Test
        func `the unimplemented answer gives nil for an optional of a noncopyable value`() {
            let shelf = Shelf(answering: Interface.Unimplemented.Answer<Shelf> { _ in })
            let note = shelf.take(1)
            let empty = note == nil
            #expect(empty)
        }
    #endif
}
