import Compiler_Test_Support
import Foundation
import Testing

@Suite
private struct `Compiler Tests` {
    @Test
    func `interface must model its own protocol`() throws {
        let diagnostic = try typecheckFailure(named: "Unmodelled Interface.swift")

        #expect(
            diagnostic.contains(
                "@Interface requires `Greeting` to declare conformance to its own `Interface`"
            )
        )
    }

    @Test
    func `one operation result cannot satisfy another result family`() throws {
        let diagnostic = try typecheckFailure(named: "Wrong Result.swift")

        #expect(
            diagnostic.contains(
                "cannot convert value of type 'Either<Counter.Increment.Failure, Counter.Increment.Output>'"
            )
        )
    }

    @Test
    func `application rejects another operation input`() throws {
        let diagnostic = try typecheckFailure(named: "Wrong Input.swift")

        #expect(diagnostic.contains("cannot convert value of type 'Counter.Limit'"))
    }

    @Test
    func `result rejects another operation output`() throws {
        let diagnostic = try typecheckFailure(named: "Wrong Output.swift")

        #expect(diagnostic.contains("cannot convert value of type 'Counter.Value'"))
    }

    @Test
    func `result rejects another operation failure`() throws {
        let diagnostic = try typecheckFailure(named: "Wrong Failure.swift")

        #expect(
            diagnostic.contains("cannot convert value of type 'Counter.Failure'")
        )
    }

    @Test
    func `elimination requires every leaf operation`() throws {
        let diagnostic = try typecheckFailure(named: "Incomplete Elimination.swift")

        #expect(diagnostic.contains("missing argument for parameter 'second' in call"))
    }

    @Test
    func `root elimination requires every child signature`() throws {
        let diagnostic = try typecheckFailure(named: "Incomplete Root Elimination.swift")

        #expect(diagnostic.contains("missing argument for parameter 'counter' in call"))
    }

    @Test
    func `product construction requires every operation`() throws {
        let diagnostic = try typecheckFailure(named: "Incomplete Product.swift")

        #expect(diagnostic.contains("missing argument for parameter 'second' in call"))
    }

    @Test
    func `call is noncopyable when an input is noncopyable`() throws {
        let diagnostic = try typecheckFailure(named: "Noncopyable Call.swift")

        #expect(diagnostic.contains("Call"))
        #expect(diagnostic.contains("conform to 'Copyable'"))
    }

    @Test
    func `call cannot carry nonescapable input while deriving stored prisms`() throws {
        let diagnostic = try typecheckFailure(
            named: "Nonescapable Call.swift"
        )

        #expect(diagnostic.contains("Token"))
        #expect(diagnostic.contains("Escapable"))
    }

    @Test
    func `signature rejects inout state transitions`() throws {
        let diagnostic = try typecheckFailure(named: "Inout Interface.swift")

        #expect(diagnostic.contains("owned value, not a state transition"))
    }

    @Test
    func `the plain form names the direct form when an input cannot be owned`() throws {
        let diagnostic = try typecheckFailure(named: "Inout Interface.swift")

        #expect(diagnostic.contains("`mutate(value:)` has an inout parameter"))
        #expect(diagnostic.contains("`@Interface(.direct)` gives closures that take the declared parameters"))
    }

    @Test
    func `the plain form refuses a standard library span written with its module`() throws {
        let diagnostic = try typecheckFailure(named: "Span Interface.swift")

        #expect(diagnostic.contains("`sum(bytes:)` takes a `Swift.Span<UInt8>`, which is nonescapable"))
    }

    @Test
    func `the compiler refuses a borrowed noncopyable value in the plain form`() throws {
        let diagnostic = try typecheckFailure(named: "Borrowed Noncopyable Interface.swift")

        #expect(diagnostic.contains("'Input' has non-Copyable type 'Token'"))
    }

    @Test
    func `the compiler refuses a nonescapable value in the plain form`() throws {
        let diagnostic = try typecheckFailure(named: "Nonescapable Interface.swift")

        #expect(diagnostic.contains("'Input' has non-Escapable type 'View'"))
    }

    @Test
    func `a direct interface has no symbols and no call`() throws {
        let diagnostic = try typecheckFailure(named: "Direct Call.swift")

        #expect(diagnostic.contains("type 'Counter' has no member 'Call'"))
        #expect(diagnostic.contains("type 'Counter' has no member 'Add'"))
    }

    @Test
    func `a plain interface cannot hold a direct child, whose calls are not data`() throws {
        let diagnostic = try typecheckFailure(named: "Direct Child.swift")

        #expect(diagnostic.contains("'Call' is not a member type of struct"))
        #expect(diagnostic.contains("(aka 'Proof.Counter')"))
    }

    @Test
    func `the direct form takes no input capabilities`() throws {
        let diagnostic = try typecheckFailure(named: "Direct Input Attributes.swift")

        #expect(diagnostic.contains("@Interface(.direct) derives no `Input`"))
    }

    @Test
    func `native Sendable rejects unsafe closure captures`() throws {
        let diagnostic = try typecheckFailure(named: "Non Sendable Capture.swift")
        #expect(diagnostic.contains("non-Sendable"))
        #expect(diagnostic.contains("reference"))
    }

    @Test
    func `an interface compiles in a client without NonisolatedNonsendingByDefault`() throws {
        let run = try compile(named: "Caller Isolation.swift")

        #expect(!run.rejected, "\(run.output)")
    }

    @Test
    func `an asynchronous operation asks a client for NonisolatedNonsendingByDefault`() throws {
        let diagnostic = try compile(named: "Caller Isolated Asynchrony.swift").output

        #expect(diagnostic.contains("needs the upcoming feature NonisolatedNonsendingByDefault"))
    }

    private func typecheckFailure(named name: String) throws -> String {
        let run = try compile(named: name)

        #expect(run.rejected, "Fixture unexpectedly typechecked")
        #expect(run.resolved, "Compiler fixture could not load its modules")
        return run.output
    }

    private func compile(named name: String) throws -> Compiler.Run {
        let products = try Compiler.Products(holding: "Interface", above: Bundle.module)
        let fixture = try #require(Bundle.module.resourceURL)
            .appendingPathComponent("Fixtures")
            .appendingPathComponent(name)
        let plugins = try products.plugins([
            "Interface Macro Plugin",
            "Product Macro Plugin",
            "Operation Macro Plugin",
            "Optic Macro Plugin",
            "Eliminator Macro Plugin",
        ])
        #if os(Windows)
            let discarded = "NUL"
        #else
            let discarded = "/dev/null"
        #endif
        return try Compiler.run(
            [
                "-enable-upcoming-feature", "MemberImportVisibility",
                "-warnings-as-errors",
                "-emit-sil",
                "-o", discarded,
                "-swift-version", "6",
                "-enable-experimental-feature", "Lifetimes",
                "-enable-experimental-feature", "MoveOnlyTuples",
                "-module-name", "Proof",
            ] + products.search + plugins + [fixture.path]
        )
    }
}
