#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Interface
    import Interface_Walk
    import Testing

    extension Allocations {
        enum Ledger {
            struct Request: Hashable, Sendable {
                var offset: Int
                var size: Int
            }

            struct Slice: Interface.Page, Sendable {
                var elements: [Int]
                var more: Bool

                func next(after input: Request) -> Request? {
                    guard more else { return nil }
                    return Request(offset: input.offset + elements.count, size: input.size)
                }
            }

            enum Failure: Swift::Error, Equatable {
                case torn
            }

            @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
            struct Entries: Entries.Interface, Sendable {
                protocol Interface {
                    func list(_ request: Allocations.Ledger.Request) async throws(Allocations.Ledger.Failure) -> Allocations.Ledger.Slice
                }
            }
        }

        static let page = Ledger.Slice(elements: [1, 2], more: false)

        static let entries = Ledger.Entries(list: { _ in Allocations.page })

        static let limit = Interface.Walk.Limit(pages: 4, items: 8)!

        @Test
        func `Interface Structured walk makes one allocation per collection it keeps`() async {
            // CEILING: The walk keeps its result in an array and the inputs it asked in a set, and the counting driver makes one allocation when it runs an async call.
            await Self.record("Interface.Structured.walk(_:from:limit:)", expected: 4) {
                Benchmark.consume(
                    try? await Self.entries.walk(
                        Ledger.Entries.List.self,
                        from: Ledger.Request(offset: 0, size: 2),
                        limit: Self.limit
                    )
                )
            }
        }
    }
#endif
