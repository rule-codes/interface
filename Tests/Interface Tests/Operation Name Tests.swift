import Interface
import Testing

enum Ledger {}

extension Ledger {
    @Interface
    struct Notes: Notes.Interface, Sendable {
        protocol Interface {
            var lines: Ledger.Notes.Lines { get }

            func void(id: Int) -> Int

            func `return`(id: Int) -> Int

            func replace(org: Int) -> Int

            func replace(org: Int, repository: Int) -> Int
        }
    }
}

extension Ledger.Notes {
    @Interface
    struct Lines: Lines.Interface, Sendable {
        protocol Interface {
            func list(note: Int) -> Int
        }
    }
}

extension Ledger.Notes {
    static let tens = Self(
        void: { $0.id * 10 },
        return: { $0.id * 20 },
        replaceOrg: { $0.org * 30 },
        replaceOrgRepository: { $0.org * 40 + $0.repository },
        lines: .init(list: { $0.note * 50 })
    )
}

@Suite struct `Operation Name Tests` {
    @Test
    func `an operation may be named by a keyword or like a type of Swift`() {
        #expect(Ledger.Notes.tens.void(id: 1) == 10)
        #expect(Ledger.Notes.tens.return(id: 1) == 20)
        #expect(Ledger.Notes.tens.return(.init(id: 2)) == 40)
        #expect(Ledger.Notes.tens.lines.list(note: 1) == 50)
    }

    @Test
    func `overloads that share their first label stay apart`() {
        #expect(Ledger.Notes.tens.replace(org: 1) == 30)
        #expect(Ledger.Notes.tens.replace(org: 1, repository: 2) == 42)
        #expect(Ledger.Notes.ReplaceOrgRepository.Input(org: 1, repository: 2).repository == 2)
    }
}
