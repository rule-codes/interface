import Interface
import Interface_Answers
import Interface_Test_Support
import Synchronization
import Testing

enum Shop {
    struct Item: Hashable, Sendable {
        var name: String
    }

    enum Failure: Swift::Error, Equatable {
        case missing
        case closed
    }

    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    struct Stock: Stock.Interface, Sendable {
        protocol Interface {
            func count(of name: String) async throws(Shop.Failure) -> Int

            func add(_ item: Shop.Item) async throws(Shop.Failure)

            func names() -> [String]
        }
    }

    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    struct Orders: Orders.Interface, Sendable {
        protocol Interface {
            func place(_ item: Shop.Item, count: Int) async throws(Shop.Failure) -> Int
            func place(rush item: Shop.Item) async throws(Shop.Failure) -> Int
        }
    }

    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    struct Desk: Desk.Interface, Sendable {
        protocol Interface {
            var orders: Shop.Orders { get }
            func total() async throws(Shop.Failure) -> Int
        }
    }

    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    struct Counter: Counter.Interface, Sendable {
        protocol Interface {
            var stock: Shop.Stock { get }
            var orders: Shop.Orders { get }
            func open() async -> Bool
        }
    }

    @Interface
    struct Till: Till.Interface, Sendable {
        protocol Interface {
            func count() throws(Shop.Failure) -> Int
        }
    }
}

extension Shop.Counter {
    static func holding(_ names: [String], open: Bool = true) -> Self {
        Self(
            open: { _ in open },
            stock: .init(
                count: { input in names.count { $0 == input.name } },
                add: { input throws(Shop.Failure) in if names.contains(input.item.name) { throw .closed } },
                names: { _ in names }
            ),
            orders: .init(
                placeItem: { input throws(Shop.Failure) in
                    guard names.contains(input.item.name) else { throw .missing }
                    return input.count
                },
                placeRush: { input throws(Shop.Failure) in
                    guard names.contains(input.item.name) else { throw .missing }
                    return 1
                }
            )
        )
    }
}

@Suite
struct `Name Tests` {
    @Test
    func `an operation gives its name`() {
        #expect(Shop.Stock.Count.name == "count")
        #expect(Shop.Stock.Names.name == "names")
        #expect(Shop.Counter.Open.name == "open")
    }

    @Test
    func `an overloaded operation is named by its symbol`() {
        #expect(Shop.Orders.PlaceItem.name == "placeItem")
        #expect(Shop.Orders.PlaceRush.name == "placeRush")
    }
}

private protocol Priced: Interface.Operation.Asynchronous where Output == Int {
    static var price: Int { get }
}

extension Shop.Orders.PlaceItem: Priced { static var price: Int { 3 } }
extension Shop.Orders.PlaceRush: Priced { static var price: Int { 7 } }
extension Shop.Desk.Total: Priced { static var price: Int { 11 } }

private protocol Pricing: Interface.List.Operations {
    static var prices: [String: Int] { get }
    static func functions<Root>(
        at path: Interface.Path<Root, Owner>,
        in recording: Interface.Recording<Root.Call>
    ) -> Functions where Root.Call: Copyable & Sendable
}

extension Interface.Empty: Pricing where Owner: Interface.Structured {
    static var prices: [String: Int] { [:] }
    static func functions<Root>(
        at path: Interface.Path<Root, Owner>,
        in recording: Interface.Recording<Root.Call>
    ) where Root.Call: Copyable & Sendable {}
}

extension Interface.Cons: Pricing where Head: Priced, Tail: Pricing, Tail.Owner == Head.Owner {
    static var prices: [String: Int] { Tail.prices.merging([Head.name: Head.price]) { first, _ in first } }
    static func functions<Root>(
        at path: Interface.Path<Root, Head.Owner>,
        in recording: Interface.Recording<Root.Call>
    ) -> Interface.Values<Head.Function, Tail.Functions> where Root.Call: Copyable & Sendable {
        .init(
            Head.function { input in
                recording.record(path.call(Head.self, input))
                return Head.price
            },
            Tail.functions(at: path, in: recording)
        )
    }
}

extension Interface.Join: Pricing where Left: Pricing, Right: Pricing, Right.Owner == Left.Owner {
    static var prices: [String: Int] { Left.prices.merging(Right.prices) { first, _ in first } }
    static func functions<Root>(
        at path: Interface.Path<Root, Left.Owner>,
        in recording: Interface.Recording<Root.Call>
    ) -> Interface.Values<Left.Functions, Right.Functions> where Root.Call: Copyable & Sendable {
        .init(Left.functions(at: path, in: recording), Right.functions(at: path, in: recording))
    }
}

private protocol Branching: Interface.List.Members {
    static func children<Root>(
        at path: Interface.Path<Root, Parent>,
        in recording: Interface.Recording<Root.Call>
    ) -> Children where Root.Call: Copyable & Sendable
}

extension Interface.Empty: Branching where Owner: Interface.Structured {
    static func children<Root>(
        at path: Interface.Path<Root, Owner>,
        in recording: Interface.Recording<Root.Call>
    ) where Root.Call: Copyable & Sendable {}
}

extension Interface.Cons: Branching
where
    Head: Interface.Member,
    Head.Value.Structure.Operations: Pricing,
    Head.Value.Structure.Members: Branching,
    Tail: Branching,
    Tail.Parent == Head.Owner
{
    static func children<Root>(
        at path: Interface.Path<Root, Head.Owner>,
        in recording: Interface.Recording<Root.Call>
    ) -> Interface.Values<Head.Value, Tail.Children> where Root.Call: Copyable & Sendable {
        let child = path.appending(Head.self)
        return .init(
            Head.Value(
                functions: Head.Value.Structure.Operations.functions(at: child, in: recording),
                children: Head.Value.Structure.Members.children(at: child, in: recording)
            ),
            Tail.children(at: path, in: recording)
        )
    }
}

extension Interface.Join: Branching where Left: Branching, Right: Branching, Right.Parent == Left.Parent {
    static func children<Root>(
        at path: Interface.Path<Root, Left.Parent>,
        in recording: Interface.Recording<Root.Call>
    ) -> Interface.Values<Left.Children, Right.Children> where Root.Call: Copyable & Sendable {
        .init(Left.children(at: path, in: recording), Right.children(at: path, in: recording))
    }
}

private func prices<Owner: Interface.Structured>(of _: Owner.Type) -> [String: Int]
where Owner.Structure.Operations: Pricing {
    Owner.Structure.Operations.prices
}

private func priced<Owner: Interface.Structured>(_: Owner.Type, in recording: Interface.Recording<Owner.Call>) -> Owner
where
    Owner.Call: Copyable & Sendable,
    Owner.Structure.Operations: Pricing,
    Owner.Structure.Members: Branching
{
    Owner(
        functions: Owner.Structure.Operations.functions(at: .root, in: recording),
        children: Owner.Structure.Members.children(at: .root, in: recording)
    )
}

@Suite
struct `Table Tests` {
    @Test
    func `a reader folds over the operations with its own constraint`() {
        #expect(prices(of: Shop.Orders.self) == ["placeItem": 3, "placeRush": 7])
    }

    @Test(.timeLimit(.minutes(1)))
    func `a reader builds a root and its children from what its folds give`() async throws {
        let recording = Interface.Recording<Shop.Desk.Call>()
        let desk = priced(Shop.Desk.self, in: recording)
        let pen = Shop.Item(name: "pen")

        #expect(try await desk.orders.place(pen, count: 40) == 3)
        #expect(try await desk.orders.place(rush: pen) == 7)
        #expect(try await desk.total() == 11)
        #expect(recording.calls == [.orders(.placeItem(pen, count: 40)), .orders(.placeRush(rush: pen)), .total()])
    }
}

private final class Tally: Interface.Answer {
    typealias Root = Shop.Counter
    // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
    let names = Mutex<[String]>([])

    func answer<O: Interface.Operation.Synchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) throws(O.Failure) -> O.Output {
        names.withLock { $0.append((path.names + [O.name]).joined(separator: ".")) }
        return try O.run(path.child(of: .holding(["pen"])), input)
    }

    func answer<O: Interface.Operation.Asynchronous>(
        _ operation: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>
    ) async throws(O.Failure) -> O.Output {
        names.withLock { $0.append((path.names + [O.name]).joined(separator: ".")) }
        return try await O.run(path.child(of: .holding(["pen"])), input)
    }
}

@Suite
struct `Answer Tests` {
    @Test(.timeLimit(.minutes(1)))
    func `one function answers every operation of an interface and of its children`() async throws {
        let tally = Tally()
        let counter = Shop.Counter(answering: tally)

        #expect(await counter.open())
        #expect(try await counter.stock.count(of: "pen") == 1)
        #expect(counter.stock.names() == ["pen"])
        #expect(try await counter.orders.place(rush: .init(name: "pen")) == 1)
        await #expect(throws: Shop.Failure.missing) {
            try await counter.orders.place(.init(name: "ink"), count: 2)
        }
        #expect(tally.names.withLock { $0 } == ["open", "stock.count", "stock.names", "orders.placeRush", "orders.placeItem"])
    }

    @Test(.timeLimit(.minutes(1)))
    func `a path names its interface, reaches it in a root and lifts its calls`() async throws {
        let path = Interface.Path<Shop.Counter, Shop.Counter>.root.appending(Shop.Counter.Structure.orders.self)
        let item = Shop.Item(name: "pen")

        #expect(path.names == ["orders"])
        #expect(try await path.child(of: .holding(["pen"])).place(item, count: 5) == 5)
        #expect(path.call(Shop.Orders.PlaceRush.self, .init(rush: item)) == Shop.Counter.Call.orders(.placeRush(rush: item)))
    }

    @Test(.timeLimit(.minutes(1)))
    func `a recording double records the calls of a whole root as the root's calls`() async throws {
        let recording = Interface.Recording<Shop.Counter.Call>()
        let counter = Shop.Counter(answering: Interface.Recorded(.holding(["pen"]), in: recording))
        let pen = Shop.Item(name: "pen")

        _ = await counter.open()
        _ = try await counter.orders.place(pen, count: 2)
        _ = counter.stock.names()
        await #expect(throws: Shop.Failure.closed) { try await counter.stock.add(pen) }

        #expect(recording.calls == [.open(), .orders(.placeItem(pen, count: 2)), .stock(.names()), .stock(.add(pen))])
    }

    @Test(.timeLimit(.minutes(1)))
    func `a sequence double answers each call with the next implementation and stays at the last`() async throws {
        let counter = Shop.Counter(
            answering: Interface.Sequence(Shop.Counter.holding([]), .holding(["pen"]), .holding(["pen", "pen"]))
        )

        #expect(try await counter.stock.count(of: "pen") == 0)
        #expect(counter.stock.names() == ["pen"])
        #expect(try await counter.stock.count(of: "pen") == 2)
        #expect(try await counter.stock.count(of: "pen") == 2)
    }

    @Test(.timeLimit(.minutes(1)))
    func `a cycle double answers each call with the next implementation and starts again`() async throws {
        let counter = Shop.Counter(answering: Interface.Cycle(Shop.Counter.holding([], open: false), .holding(["pen"])))

        #expect(await counter.open() == false)
        #expect(try await counter.stock.count(of: "pen") == 1)
        #expect(await counter.open() == false)
        #expect(counter.stock.names() == ["pen"])
    }

    @Test(.timeLimit(.minutes(1)))
    func `a logged interface tells of each call, its return and its failure, and answers as its base`() async throws {
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        let entries = Mutex<[String]>([])
        let counter = Shop.Counter(
            answering: Interface.Logged(.holding(["pen"])) { entry in entries.withLock { $0.append(entry.description) } }
        )

        #expect(counter.stock.names() == ["pen"])
        await #expect(throws: Shop.Failure.missing) { try await counter.orders.place(rush: .init(name: "ink")) }
        #expect(
            entries.withLock { $0 } == [
                "stock.names called", "stock.names returned", "orders.placeRush called", "orders.placeRush threw missing",
            ]
        )
    }

    @Test(.timeLimit(.minutes(1)))
    func `a logged interface tells of an asynchronous return and of a synchronous failure`() async {
        // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
        let entries = Mutex<[String]>([])
        let counter = Shop.Counter(
            answering: Interface.Logged(.holding(["pen"])) { entry in entries.withLock { $0.append(entry.description) } }
        )
        let till = Shop.Till(
            answering: Interface.Logged(Shop.Till { _ throws(Shop.Failure) in throw .closed }) { entry in
                entries.withLock { $0.append(entry.description) }
            }
        )

        #expect(await counter.open())
        #expect(throws: Shop.Failure.closed) { try till.count() }
        #expect(entries.withLock { $0 } == ["open called", "open returned", "count called", "count threw closed"])
    }

    @Test(.timeLimit(.minutes(1)))
    func `a dry run performs the calls it is told to and leaves the others to the stand-in`() async throws {
        let live = Interface.Recording<Shop.Counter.Call>()
        let asked = Interface.Recording<Shop.Counter.Call>()
        let counter = Shop.Counter(
            answering: Interface.Dry(
                Shop.Counter(answering: Interface.Recorded(.holding(["pen"]), in: live)),
                instead: .holding([])
            ) { call in
                asked.record(copy call)
                if case .orders = call { return false }
                return true
            }
        )
        let pen = Shop.Item(name: "pen")

        #expect(try await counter.stock.count(of: "pen") == 1)
        await #expect(throws: Shop.Failure.missing) { try await counter.orders.place(pen, count: 2) }
        #expect(live.calls == [.stock(.count(of: "pen"))])
        #expect(asked.calls == [.stock(.count(of: "pen")), .orders(.placeItem(pen, count: 2))])
    }

    @Test
    func `a forwarding answer and a dry run answer a synchronous call as the implementation they choose`() {
        let forwarded = Shop.Counter(answering: Interface.Forward(.holding(["pen"])))
        #expect(forwarded.stock.names() == ["pen"])

        let performed = Shop.Counter(answering: Interface.Dry(.holding(["pen"]), instead: .holding(["ink"])) { _ in true })
        #expect(performed.stock.names() == ["pen"])

        let stoodIn = Shop.Counter(answering: Interface.Dry(.holding(["pen"]), instead: .holding(["ink"])) { _ in false })
        #expect(stoodIn.stock.names() == ["ink"])
    }
}
