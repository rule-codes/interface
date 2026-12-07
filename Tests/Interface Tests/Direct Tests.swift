import Interface
import Testing

private struct Token: ~Copyable {
    var value: Int
}

private struct Parcel {
    var weight: Int
}

private enum Refusal: Swift.Error, Equatable {
    case empty
}

@Interface
private struct Journal: Journal.Interface {
    fileprivate protocol Interface {
        func append(_ line: String) -> Int
    }
}

extension Journal.Append.Input: Hashable, Sendable {}

@Interface(.direct)
private struct Bench: Bench.Interface {
    fileprivate protocol Interface {
        func peek(_ token: borrowing Token) -> Int
        func sum(_ bytes: borrowing Span<UInt8>) -> Int
        func bump(_ value: inout Int, by step: Int)
        func take(_ token: consuming Token) -> Int
        func ship(_ parcel: sending Parcel) async throws(Refusal) -> Token
        var journal: Journal { get }
    }
}

@Interface(.direct)
private struct Doubler: Sendable, Doubler.Interface {
    fileprivate protocol Interface {
        func callAsFunction(_ value: Int) -> Int
    }
}

public struct Sheet: Sendable {
    public var marks: [Int]
}

public enum Smudge: Swift.Error, Sendable, Equatable {
    case full
}

/// The shape of the design's example: public, `Sendable`, a borrowed value, an `inout` value and a typed failure.
@Interface(.direct)
public struct Painter: Sendable, Painter.Interface {
    public protocol Interface {
        func paint(_ mark: borrowing Int, into sheet: inout Sheet) throws(Smudge)
        func copy(_ sheet: borrowing Sheet, _ times: Int) throws(Smudge) -> [Sheet]
    }
}

private func bench() -> Bench {
    Bench(
        peek: { token in token.value },
        sum: { bytes in
            var total = 0
            for index in bytes.indices { total += Int(bytes[index]) }
            return total
        },
        bump: { value, step in value += step },
        take: { token in token.value },
        ship: { parcel async throws(Refusal) in
            guard parcel.weight > 0 else { throw .empty }
            return Token(value: parcel.weight)
        },
        journal: Journal(append: { $0.line.count })
    )
}

@Suite
struct `Direct Tests` {
    @Test
    func `a closure borrows a noncopyable value and the caller keeps it`() {
        let token = Token(value: 7)
        #expect(bench().peek(token) == 7)
        #expect(token.value == 7)
    }

    @Test
    func `a closure reads a span`() {
        let bytes: [UInt8] = [1, 2, 3]
        #expect(bench().sum(bytes.span) == 6)
    }

    @Test
    func `a closure mutates the caller's value`() {
        var value = 1
        bench().bump(&value, by: 4)
        #expect(value == 5)
    }

    @Test
    func `a closure consumes a noncopyable value`() {
        #expect(bench().take(Token(value: 9)) == 9)
    }

    @Test
    func `an asynchronous operation keeps its typed failure and its noncopyable result`() async throws {
        let token = try await bench().ship(Parcel(weight: 3))
        #expect(token.value == 3)
        do throws(Refusal) {
            _ = try await bench().ship(Parcel(weight: 0))
            Issue.record("an empty parcel was shipped")
        } catch {
            #expect(error == .empty)
        }
    }

    @Test
    func `a child of either form is a coordinate of the product`() {
        var value = bench()
        #expect(value.journal.append("abc") == 3)
        value.journal = Journal(append: { _ in 0 })
        #expect(value.journal.append("abc") == 0)
        #expect(value.product.journal.append("abc") == 0)
    }

    @Test
    func `a public Sendable interface borrows, mutates and throws its typed failure`() throws {
        let painter = Painter(
            paint: { (mark: borrowing Int, sheet: inout Sheet) throws(Smudge) in
                guard sheet.marks.count < 2 else { throw .full }
                sheet.marks.append(copy mark)
            },
            copy: { (sheet: borrowing Sheet, times: Int) throws(Smudge) in Array(repeating: copy sheet, count: times) }
        )
        var sheet = Sheet(marks: [])
        try painter.paint(1, into: &sheet)
        try painter.paint(2, into: &sheet)
        #expect(sheet.marks == [1, 2])
        #expect(throws: Smudge.full) { try painter.paint(3, into: &sheet) }
        #expect(try painter.copy(sheet, 2).count == 2)
    }

    @Test
    func `an unlabelled callAsFunction is the unlabelled initializer`() {
        let double = Doubler { $0 * 2 }
        #expect(double(21) == 42)
    }
}
