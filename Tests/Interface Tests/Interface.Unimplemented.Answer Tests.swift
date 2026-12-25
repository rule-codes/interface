import Interface
import Synchronization
import Testing

enum Feed {
    enum Failure: Interface.Unimplemented.Carrier, Equatable {
        case unimplemented(String)

        static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self { .unimplemented(error.operation) }
    }

    @Interface
    struct Source: Source.Interface, Sendable {
        protocol Interface {
            func ticks() -> AsyncStream<Int>

            func lines() -> AsyncThrowingStream<Int, any Swift.Error>

            func save() async throws(Feed.Failure) -> Int
        }
    }
}

#if !hasFeature(Embedded)
    @Suite
    struct `Interface.Unimplemented.Answer Tests` {
        @Test(.timeLimit(.minutes(1)))
        func `an unimplemented function answers a stream that ends at once`() async throws {
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
            let operations = Mutex<[String]>([])
            let source = Feed.Source(
                answering: Interface.Unimplemented.Answer<Feed.Source> { error in
                    operations.withLock { $0.append(error.operation) }
                }
            )

            for await tick in source.ticks() {
                Issue.record("the stream gave \(tick)")
            }
            for try await line in source.lines() {
                Issue.record("the stream gave \(line)")
            }
            #expect(operations.withLock { $0 } == ["ticks", "lines"])
        }

        @Test(.timeLimit(.minutes(1)))
        func `an unimplemented asynchronous function reports the call and throws its failure`() async {
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
            let operations = Mutex<[String]>([])
            let source = Feed.Source(
                answering: Interface.Unimplemented.Answer<Feed.Source> { error in
                    operations.withLock { $0.append(error.operation) }
                }
            )

            await #expect(throws: Feed.Failure.unimplemented("save")) { try await source.save() }
            #expect(operations.withLock { $0 } == ["save"])
        }
    }
#endif
