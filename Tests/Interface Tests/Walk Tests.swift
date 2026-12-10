import Either
import Interface
import Interface_Walk
import Testing

private enum Ledger {
    struct Request: Hashable, Sendable {
        var offset: Int
        var size: Int
    }

    struct Slice: Interface.Page, Equatable, Sendable {
        var elements: [Int]
        var more: Bool
        var jump: Int?

        func next(after input: Request) -> Request? {
            guard more else { return nil }
            return Request(offset: jump ?? input.offset + elements.count, size: input.size)
        }
    }

    enum Failure: Swift::Error, Equatable {
        case torn
    }

    @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
    struct Entries: Entries.Interface, Sendable {
        protocol Interface {
            func list(_ request: Ledger.Request) async throws(Ledger.Failure) -> Ledger.Slice
        }
    }
}

extension Ledger.Entries {
    fileprivate static func counting(to count: Int) -> Self {
        Self(list: { input in
            let end = min(input.request.offset + input.request.size, count)
            return Ledger.Slice(elements: Array(input.request.offset..<end), more: end < count)
        })
    }
}

@Suite
struct `Walk Tests` {
    private typealias Refusal = Either<Ledger.Failure, Interface.Walk.Error>

    @Test
    func `a walk reads every page from the first input on`() async throws {
        let limit = try #require(Interface.Walk.Limit(pages: 10, items: 100))
        let entries = try await Ledger.Entries.counting(to: 7)
            .walk(Ledger.Entries.List.self, from: .init(offset: 1, size: 3), limit: limit)
        #expect(entries == [1, 2, 3, 4, 5, 6])
    }

    @Test
    func `a walk stops at its limit of pages and at its limit of items`() async throws {
        let ledger = Ledger.Entries.counting(to: 7)
        let first = Ledger.Request(offset: 0, size: 3)

        await #expect(throws: Refusal.right(.pages)) {
            try await ledger.walk(Ledger.Entries.List.self, from: first, limit: try #require(.init(pages: 2, items: 100)))
        }
        await #expect(throws: Refusal.right(.items)) {
            try await ledger.walk(Ledger.Entries.List.self, from: first, limit: try #require(.init(pages: 10, items: 5)))
        }
        #expect(try await ledger.walk(Ledger.Entries.List.self, from: first, limit: try #require(.init(pages: 3, items: 7))).count == 7)
        #expect(Interface.Walk.Limit(pages: 0, items: 1) == nil)
        #expect(Interface.Walk.Limit(pages: 1, items: 0) == nil)
    }

    @Test
    func `a walk refuses an input that a page names for the second time`() async throws {
        let ledger = Ledger.Entries(list: { input in
            Ledger.Slice(elements: [input.request.offset], more: true, jump: input.request.offset == 0 ? 1 : 0)
        })
        await #expect(throws: Refusal.right(.cycle)) {
            try await ledger.walk(
                Ledger.Entries.List.self,
                from: .init(offset: 0, size: 1),
                limit: try #require(.init(pages: 10, items: 100))
            )
        }
    }

    @Test
    func `a walk passes on the operation's failure`() async throws {
        let ledger = Ledger.Entries(list: { _ throws(Ledger.Failure) in throw .torn })
        await #expect(throws: Refusal.left(.torn)) {
            try await ledger.walk(
                Ledger.Entries.List.self,
                from: .init(offset: 0, size: 1),
                limit: try #require(.init(pages: 1, items: 1))
            )
        }
    }
}
