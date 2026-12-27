import Either
import Interface
import Interface_Test_Support
import Source
import Testing

private enum Failure: Interface.Unimplemented.Carrier, Equatable {
    case missing(String)

    static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self { .missing(error.operation) }
}

@Suite
struct `Error Tests` {
    private static let error = Interface.Unimplemented.Error(
        interface: "Store",
        operation: "save",
        location: Source.Location(fileID: "Module/File.swift", filePath: "/Module/File.swift", line: 3, column: 1)
    )

    @Test
    func `the error names the interface, the operation and where it was made`() {
        #expect(Self.error.description.hasPrefix("Store.save is not implemented (created at "))
        #expect(Self.error == Self.error)
    }

    @Test
    func `a representable failure carries the error, also as the right of an either`() {
        #expect(Failure.unimplemented(Self.error) == .missing("save"))
        let either: Either<Never, Failure> = .unimplemented(Self.error)
        guard case .right(let failure) = either else { return }
        #expect(failure == .missing("save"))
    }
}

@Suite
struct `Double Tests` {
    @Test
    func `a recording keeps every call in order`() {
        let recording = Interface.Recording<Int>()
        #expect(recording.isEmpty)
        recording.record(1)
        recording.record(2)
        #expect(recording.calls == [1, 2])
        #expect(recording.first == 1)
        #expect(recording.last == 2)
        #expect(recording.count == 2)
        recording.reset()
        #expect(recording.isEmpty)
    }

    @Test
    func `a sequence stays on its last value and a cycle starts again`() {
        let sequence = Interface.Sequence(1, 2)
        #expect([sequence(), sequence(), sequence()] == [1, 2, 2])
        let cycle = Interface.Cycle(1, 2)
        #expect([cycle(), cycle(), cycle()] == [1, 2, 1])
    }

    @Test
    func `a sequence and a cycle of one value always give it`() {
        let sequence = Interface.Sequence(7)
        #expect([sequence(), sequence()] == [7, 7])
        let cycle = Interface.Cycle(7)
        #expect([cycle(), cycle()] == [7, 7])
    }
}
