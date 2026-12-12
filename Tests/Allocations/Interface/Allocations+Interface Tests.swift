#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Either
    import Interface
    import Source
    import Testing
    import Text

    extension Allocations {
        struct Failure: Interface.Unimplemented.Representable {
            let error: Interface.Unimplemented.Error

            static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self {
                Self(error: error)
            }
        }

        static let error = Interface.Unimplemented.Error(
            interface: "a",
            operation: "b",
            location: Source.Location(
                fileID: "a",
                filePath: "/a",
                line: Text.Line.Number(1),
                column: Text.Line.Column(_unchecked: Cardinal.one)
            )
        )

        @Test
        func `Interface Unimplemented Error init makes no allocation`() {
            Self.record("Interface.Unimplemented.Error.init(interface:operation:location:)", expected: 0) {
                Benchmark.consume(
                    Interface.Unimplemented.Error(interface: "a", operation: "b", location: Self.error.location)
                )
            }
        }

        @Test
        func `Interface Unimplemented Error description makes at most one allocation`() {
            Self.record("Interface.Unimplemented.Error.description", expected: 1) {
                Benchmark.consume(Self.error.description)
            }
        }

        @Test
        func `Either unimplemented makes no allocation`() {
            Self.record("Either.unimplemented(_:)", expected: 0) {
                Benchmark.consume(Either<Failure, Failure>.unimplemented(Self.error))
            }
        }
    }
#endif
