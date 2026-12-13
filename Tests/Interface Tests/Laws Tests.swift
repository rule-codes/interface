import Interface
import Interface_Test_Support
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
        let root = Interface.Path<Shop.Counter, Shop.Counter>.root
        let leaf = Interface.Path<Shop.Counter, Shop.Counter>.root.appending(Shop.Counter.Structure.orders.self)
        #expect(Interface.Laws.associative(root, leaf, Shop.Orders.PlaceRush.self, .init(rush: pen)))
    }

    @Test
    func `an interface built from the forwarding answer answers as its base`() async {
        #expect(await Interface.Laws.forward(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, as: .holding(["pen"])))
        #expect(await Interface.Laws.forward(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, as: .holding([])))
        #expect(await Interface.Laws.forward(Shop.Counter.Open.self, .init(), at: .root, as: .holding([], open: false)))
    }

    @Test
    func `a recorded interface answers as its base and records the one call`() async {
        #expect(await Interface.Laws.recorded(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, as: .holding(["pen"])))
        #expect(await Interface.Laws.recorded(Shop.Orders.PlaceRush.self, .init(rush: pen), at: orders, as: .holding([])))
    }

    @Test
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

    @Test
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
}
