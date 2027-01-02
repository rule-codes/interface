import Interface
import Interface_Test_Support
import Operation
import Source
import Standard_Library_Extensions_Test_Support
import Testing

extension Shop.Desk {
    fileprivate static func over(_ counter: Shop.Counter) -> Self {
        Self(
            total: { _ throws(Shop.Failure) in
                try await counter.stock.count(of: "pen") + counter.orders.place(rush: .init(name: "pen"))
            },
            orders: counter.orders
        )
    }

    fileprivate static func total() -> Operation.Program<Shop.Counter.Call, Int, Shop.Failure> {
        let root = Interface::Interface.Path<Shop.Counter, Shop.Counter>.root
        return .call(root.appending(Shop.Counter.Structure.stock.self), Shop.Stock.Count.self, .init(of: "pen")) { count in
            do throws(Shop.Failure) {
                let count = try count()
                return .call(root.appending(Shop.Counter.Structure.orders.self), Shop.Orders.PlaceRush.self, .init(rush: .init(name: "pen")))
                    .map { count + $0 }
            } catch {
                return .failed(error)
            }
        }
    }

    fileprivate static func programmed(_ counter: Shop.Counter) -> Self {
        Self(total: { _ throws(Shop.Failure) in try await total().run(on: counter) }, orders: counter.orders)
    }

    fileprivate static func doubled(_ desk: Shop.Desk) -> Self {
        Self(
            total: { _ throws(Shop.Failure) in
                try await desk.total() + desk.orders.place(.init(name: "pen"), count: 2)
            },
            orders: desk.orders
        )
    }
}

@Suite
struct `Laws Tests` {
    let pen = Shop.Item(name: "pen")
    let orders = Interface.Path<Shop.Counter, Shop.Counter>.root.appending(Shop.Counter.Structure.orders.self)

    @Test
    func `a member embeds the calls of its interface and gives them back`() {
        #expect(Interface.Laws.member(Shop.Counter.Structure.orders.self, .placeRush(rush: pen)))
        #expect(Interface.Laws.member(Shop.Counter.Structure.stock.self, .names()))
    }

    @Test
    func `a path gives back the input of a call it made, and the root path is its identity`() {
        #expect(Interface.Laws.path(orders, Shop.Orders.PlaceRush.self, .init(rush: pen)))
        #expect(Interface.Laws.path(.root, Shop.Counter.Open.self, .init()))
        #expect(orders.input(of: Shop.Orders.PlaceItem.self, from: .stock(.names())) == nil)
        #expect(orders.input(of: Shop.Orders.PlaceItem.self, from: .orders(.placeRush(rush: pen))) == nil)
    }

    @Test
    func `appending paths is associative, on names and on calls`() {
        let root = Interface::Interface.Path<Shop.Counter, Shop.Counter>.root
        let leaf = Interface.Path<Shop.Counter, Shop.Counter>.root.appending(Shop.Counter.Structure.orders.self)
        #expect(Interface.Laws.associative(root, leaf, Shop.Orders.PlaceRush.self, .init(rush: pen)))
    }

    @Test(.hang)
    func `an interface built from the forwarding answer answers as its base`() async {
        #expect(await Interface.Laws.forward(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, as: .holding(["pen"])))
        #expect(await Interface.Laws.forward(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, as: .holding([])))
        #expect(await Interface.Laws.forward(Shop.Counter.Open.self, .init(), at: .root, as: .holding([], open: false)))
    }

    @Test(.hang)
    func `a recorded interface answers as its base and records the one call`() async {
        #expect(await Interface.Laws.recorded(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, as: .holding(["pen"])))
        #expect(await Interface.Laws.recorded(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, as: .holding([])))
    }

    @Test(.hang)
    func `a map runs the calls of its base that its program names, in order`() async {
        #expect(
            await Interface.Laws.traces(
                Shop.Desk.over,
                Shop.Desk.Total.self,
                .init(),
                at: .root,
                on: .holding(["pen"]),
                as: [.stock(.count(of: "pen")), .orders(.placeRush(rush: pen))]
            )
        )
        #expect(
            await Interface.Laws.traces(
                Shop.Desk.over,
                Shop.Orders.PlaceRush.self,
                .init(rush: pen),
                at: Interface.Path<Shop.Desk, Shop.Desk>.root.appending(Shop.Desk.Structure.orders.self),
                on: .holding(["pen"]),
                as: [.orders(.placeRush(rush: pen))]
            )
        )
    }

    @Test(.hang)
    func `a program of calls of children runs the calls it names, in order, and answers as the map it replaces`() async throws {
        var trace: [Shop.Counter.Call] = []
        let total = try await Shop.Desk.total().run(on: .holding(["pen"])) { trace.append($0) }
        #expect(total == 2)
        #expect(trace == [.stock(.count(of: "pen")), .orders(.placeRush(rush: pen))])
        #expect(
            await Interface.Laws.traces(
                Shop.Desk.programmed,
                Shop.Desk.Total.self,
                .init(),
                at: .root,
                on: .holding(["pen"]),
                as: [.stock(.count(of: "pen")), .orders(.placeRush(rush: pen))]
            )
        )
        await #expect(throws: Shop.Failure.missing) { try await Shop.Desk.programmed(.holding([])).total() }
    }

    @Test(.hang)
    func `the calls of a composite of two maps are the calls of the first map for each call of the second`() async {
        #expect(
            await Interface.Laws.composite(
                Shop.Desk.over,
                then: Shop.Desk.doubled,
                Shop.Desk.Total.self,
                .init(),
                at: .root,
                on: Shop.Counter.holding(["pen"])
            )
        )
    }

    @Test(.hang)
    func `two subjects are alike where a call fails the same way on both, or on neither`() async {
        let call: (Shop.Counter) async throws(Shop.Failure) -> Void = { counter throws(Shop.Failure) in
            _ = try await counter.orders.place(rush: .init(name: "pen"))
        }
        #expect(await Interface.Laws.alike(.holding(["pen"]), .holding(["pen"]), call))
        #expect(await Interface.Laws.alike(.holding([]), .holding([]), call))
        #expect(await Interface.Laws.alike(Shop.Counter.holding(["pen"]), .holding([]), call) == false)
    }

    @Test(.hang)
    func `an interface built from an answer gives at each operation what the answer gives`() async {
        let names = Interface.Path<Shop.Counter, Shop.Counter>.root.appending(Shop.Counter.Structure.stock.self)
        for stock in [["pen"], []] {
            let answer = Interface.Forward(Shop.Counter.holding(stock))
            #expect(await Interface.Laws.synchronous(Shop.Stock.Names.self, .init(), at: names, from: answer))
            #expect(await Interface.Laws.asynchronous(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, from: answer))
        }
    }

    @Test(.hang)
    func `a child of an interface built from an answer answers as the child built from it at its path`() async {
        let answer = Interface.Forward(Shop.Counter.holding(["pen"]))
        #expect(await Interface.Laws.answerable(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, from: answer))
    }

    @Test
    func `the call of a primary operation holds its input`() {
        #expect(Interface.Laws.primary(Doubling.self, .init(21)))
    }

    @Test
    func `a failure that carries the unimplemented error tells two operations apart`() {
        let location = Source.Location(fileID: "Module/File.swift", filePath: "/File.swift", line: 3, column: 5)
        let read = Interface.Unimplemented.Error(interface: "Files", operation: "read", location: location)
        let write = Interface.Unimplemented.Error(interface: "Files", operation: "write", location: location)
        #expect(Interface.Laws.carried(Missing.self, read, write))
        #expect(Interface.Laws.carried(Missing.self, read, read))
        #expect(!Interface.Laws.carried(Silent.self, read, write))
    }
}

@Interface private struct Doubling: Doubling.Interface {
    protocol Interface { func callAsFunction(_ value: Int) -> Int }
}

extension Doubling.Run.Input: Equatable {}

private struct Missing: Interface.Unimplemented.Carrier, Equatable {
    let operation: String

    static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self { Self(operation: error.operation) }
}

private struct Silent: Interface.Unimplemented.Carrier, Equatable {
    static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self { Self() }
}
