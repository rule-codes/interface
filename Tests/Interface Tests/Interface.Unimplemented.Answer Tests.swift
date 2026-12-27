import Interface
import Source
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

    @Interface
    struct Archive: Archive.Interface, Sendable {
        protocol Interface {
            func load() throws(Interface::Interface.Unimplemented.Error) -> Int

            func size() -> Int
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

        @Test
        func `an unimplemented function whose failure is the error itself throws it, with the place the answer was made`() {
            let answer = Interface.Unimplemented.Answer<Feed.Archive>(fileID: "Module/File.swift", filePath: "/File.swift", line: 3, column: 5) { _ in }
            let error = Interface.Unimplemented.Error(
                interface: "Archive",
                operation: "load",
                location: Source.Location(fileID: "Module/File.swift", filePath: "/File.swift", line: 3, column: 5)
            )

            #expect(throws: error) { try Feed.Archive(answering: answer).load() }
        }

        @Test
        func `an unimplemented answer knows the line it was made on`() {
            let answer = Interface.Unimplemented.Answer<Feed.Archive> { _ in }
            let next: Text.Line.Number = #line

            #expect(answer.location.line.underlying + 1 == next.underlying)
            #expect(answer.location.file.id == #fileID)
        }

        #if os(macOS) || os(Linux) || os(Windows)
            @Test(.timeLimit(.minutes(1)))
            func `an unimplemented function with neither an empty output nor a failure stops the process`() async {
                await #expect(processExitsWith: .failure) {
                    _ = Feed.Archive(answering: Interface.Unimplemented.Answer<Feed.Archive> { _ in }).size()
                }
            }
        #endif
    }
#endif
