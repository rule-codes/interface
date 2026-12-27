#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Interface
    import Interface_Answers
    import Testing

    extension Allocations {
        enum Bank {
            enum Failure: Swift::Error, Equatable {
                case closed
            }

            @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
            struct Vault: Vault.Interface, Sendable {
                protocol Interface {
                    func balance() -> Int
                    func deposit(_ amount: Int) async throws(Allocations.Bank.Failure) -> Int
                }
            }

            @Interface(inputConformances: ["Swift.Hashable", "Swift.Sendable"])
            struct Branch: Branch.Interface, Sendable {
                protocol Interface {
                    var vault: Allocations.Bank.Vault { get }
                    func open() -> Bool
                }
            }
        }

        static let vault = Bank.Vault(balance: { _ in 1 }, deposit: { input in input.amount })

        static let branch = Bank.Branch(open: { _ in true }, vault: vault)

        static let logged = Interface.Logged(branch, log: { _ in })

        static let dry = Interface.Dry(branch, instead: branch, performs: { _ in true })

        static let root = Interface.Path<Bank.Branch, Bank.Branch>.root

        static let path = root.appending(Bank.Branch.Structure.vault.self)

        static let entry = Interface.Logged<Bank.Branch>.Entry(interface: ["vault"], operation: "balance", event: .called)

        @Test
        func `Interface Logged init makes no allocation`() {
            Self.record("Interface.Logged.init(_:log:)", expected: 0) {
                Benchmark.consume(Interface.Logged(Self.branch, log: { _ in }))
            }
        }

        @Test
        func `Interface Logged answer makes no allocation`() {
            Self.record("Interface.Logged.answer(_:_:at:)", expected: 0) {
                Benchmark.consume(Self.logged.answer(Bank.Vault.Balance.self, .init(), at: Self.path))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Interface Logged answer async makes one allocation of the driver`() async {
            // CEILING: The counting driver makes one allocation when it runs an async call; the synchronous answer makes none.
            await Self.record("Interface.Logged.answer(_:_:at:)", expected: 1) {
                do {
                    Benchmark.consume(try await Self.logged.answer(Bank.Vault.Deposit.self, .init(1), at: Self.path))
                } catch {}
            }
        }

        @Test
        func `Interface Logged Entry init makes no allocation`() {
            Self.record("Interface.Logged.Entry.init(interface:operation:event:)", expected: 0) {
                Benchmark.consume(
                    Interface.Logged<Bank.Branch>.Entry(interface: Self.entry.interface, operation: "balance", event: .called)
                )
            }
        }

        @Test
        func `Interface Logged Entry description makes at most one allocation`() {
            Self.record("Interface.Logged.Entry.description", expected: 1) {
                Benchmark.consume(Self.entry.description)
            }
        }

        @Test
        func `Interface Unimplemented Answer init makes at most one allocation`() {
            // CEILING: The path of the file the answer was made in is kept in storage of its own.
            Self.record("Interface.Unimplemented.Answer.init(fileID:filePath:line:column:report:)", expected: 1) {
                Benchmark.consume(Interface.Unimplemented.Answer<Bank.Branch> { _ in })
            }
        }

        @Test
        func `Interface Dry init makes no allocation`() {
            Self.record("Interface.Dry.init(_:instead:performs:)", expected: 0) {
                Benchmark.consume(Interface.Dry(Self.branch, instead: Self.branch, performs: { _ in true }))
            }
        }

        @Test
        func `Interface Dry answer makes no allocation`() {
            Self.record("Interface.Dry.answer(_:_:at:)", expected: 0) {
                Benchmark.consume(Self.dry.answer(Bank.Vault.Balance.self, .init(), at: Self.path))
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Interface Dry answer async makes one allocation of the driver`() async {
            // CEILING: The counting driver makes one allocation when it runs an async call; the synchronous answer makes none.
            await Self.record("Interface.Dry.answer(_:_:at:)", expected: 1) {
                do {
                    Benchmark.consume(try await Self.dry.answer(Bank.Vault.Deposit.self, .init(1), at: Self.path))
                } catch {}
            }
        }

        @Test
        func `Interface Structured init answering makes one allocation per closure`() {
            // CEILING: Each operation of the branch and of its vault is answered by a closure, and the vault gets a path of its own:
            // the eleven of Cons.children, and four for the branch's own operation.
            Self.record("Interface.Structured.init(answering:)", expected: 15) {
                Benchmark.consume(Bank.Branch(answering: Self.logged))
            }
        }

        @Test
        func `Interface Structured init answering at makes one allocation per closure`() {
            // CEILING: Each operation of the vault is answered by a closure that holds the answer and the path.
            Self.record("Interface.Structured.init(answering:at:)", expected: 6) {
                Benchmark.consume(Bank.Vault(answering: Self.logged, at: Self.path))
            }
        }

        @Test
        func `Interface Path root makes no allocation`() {
            Self.record("Interface.Path.root", expected: 0) {
                Benchmark.consume(Interface.Path<Bank.Branch, Bank.Branch>.root)
            }
        }

        @Test
        func `Interface Path appending makes five allocations`() {
            // CEILING: A path keeps its names in one array and composes its lens (get and set) and its prism (embed and extract)
            // as four closures, one context each.
            Self.record("Interface.Path.appending(_:)", expected: 5) {
                Benchmark.consume(Self.root.appending(Bank.Branch.Structure.vault.self))
            }
        }

        @Test
        func `Interface Path child makes no allocation`() {
            Self.record("Interface.Path.child(of:)", expected: 0) {
                Benchmark.consume(Self.path.child(of: Self.branch))
            }
        }

        @Test
        func `Interface Path call operation makes no allocation`() {
            Self.record("Interface.Path.call(_:_:)", expected: 0) {
                Benchmark.consume(Self.path.call(Bank.Vault.Balance.self, .init()))
            }
        }

        @Test
        func `Interface Operation Synchronous function makes three allocations`() {
            // CEILING: The function is a closure whose context holds the answer and the path; the synchronous form makes two more than the async one.
            Self.record("Interface.Operation.Synchronous.function(answering:at:)", expected: 3) {
                Benchmark.consume(Bank.Vault.Balance.function(answering: Self.logged, at: Self.path))
            }
        }

        @Test
        func `Interface Operation Asynchronous function makes one allocation`() {
            // CEILING: The function is a closure whose context holds the answer and the path.
            Self.record("Interface.Operation.Asynchronous.function(answering:at:)", expected: 1) {
                Benchmark.consume(Bank.Vault.Deposit.function(answering: Self.logged, at: Self.path))
            }
        }

        @Test
        func `Interface Empty functions makes no allocation`() {
            Self.record("Interface.Empty.functions(answering:at:)", expected: 0) {
                Benchmark.consume(Interface.Empty<Bank.Vault>.functions(answering: Self.logged, at: Self.path))
            }
        }

        @Test
        func `Interface Empty children makes no allocation`() {
            Self.record("Interface.Empty.children(answering:at:)", expected: 0) {
                Benchmark.consume(Interface.Empty<Bank.Vault>.children(answering: Self.logged, at: Self.path))
            }
        }

        @Test
        func `Interface Cons functions makes one allocation per closure`() {
            // CEILING: Each operation is answered by a closure: three for the synchronous balance, one for the async deposit.
            Self.record("Interface.Cons.functions(answering:at:)", expected: 4) {
                Benchmark.consume(Bank.Vault.Structure.Operations.functions(answering: Self.logged, at: Self.path))
            }
        }

        @Test
        func `Interface Cons children makes one allocation per closure`() {
            // CEILING: The child is answered at a path of its own, five as Path.appending, and each of its operations by a closure,
            // six as Structured.init(answering:at:).
            Self.record("Interface.Cons.children(answering:at:)", expected: 11) {
                Benchmark.consume(Bank.Branch.Structure.Members.children(answering: Self.logged, at: Self.root))
            }
        }
    }
#endif
