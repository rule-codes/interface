import Interface
import Testing

@Interface private struct SendingDomain: SendingDomain.Interface {
    protocol Interface {
        var update: SendingUpdate { get }
        var delete: SendingDelete { get }
    }
}
@Interface private struct SendingUpdate: SendingUpdate.Interface {
    protocol Interface {
        func callAsFunction(_ id: Int) async throws(CancellationError)
        var complete: SendingComplete { get }
    }
}
@Interface private struct SendingComplete: SendingComplete.Interface {
    protocol Interface { func callAsFunction(_ id: Int, _ completed: Bool) async throws(CancellationError) }
}
@Interface private struct SendingDelete: SendingDelete.Interface {
    protocol Interface { func callAsFunction(_ id: Int) async throws(CancellationError) }
}

@Test func `child embeddings are properties and preserve the canonical call`() async throws {
    var calls: [SendingDomain.Call] = []
    let sender = SendingDomain.Call.sending { calls.append($0) }
    let update = sender[keyPath: \.update]
    update.complete(1, true)
    sender.delete(2)
    #expect(calls[0] == .update.complete(1, true))
    #expect(calls[1] == .delete(2))

    var completed = false
    var deleted = false
    let owner = SendingDomain(
        update: .init({ _ in }, complete: .init { completed = $0.id == 1 && $0.completed }),
        delete: .init { deleted = $0.id == 2 }
    )
    for call in calls { try await owner(call) }
    #expect(completed && deleted)
}

@Test func `primary implementation needs no run label even beside other operations`() async throws {
    var invoked = false
    let update = SendingUpdate({ invoked = $0.id == 3 }, complete: .init { _ in })
    try await update(3)
    #expect(invoked)
}

// Generic result parameters must not shadow a domain called Root.
private enum NamedDomain {
    @Interface struct Root: Root.Interface {
        protocol Interface { func callAsFunction(_ value: Int) }
    }
}

@Test private func `root named domain preserves its input type`() async throws {
    var value = 0
    var calls: [NamedDomain.Root.Call] = []
    NamedDomain.Root.Call.sending { calls.append($0) }(7)
    try await NamedDomain.Root({ value = $0.value })(calls[0])
    #expect(value == 7)
}

@Test func `deletion projection composes case extraction with input forwarding`() {
    let deleting: (SendingDomain.Call) -> Int? = \.delete?.id
    let path: KeyPath<SendingDomain.Call, Int?> = \.delete?.id
    let deletion = SendingDomain.Call.delete(2)
    #expect(deleting(deletion) == 2)
    #expect(deletion[keyPath: path] == 2)
    #expect(deleting(.update(3)) == nil)
    #expect(deleting(.update.complete(3, true)) == nil)
}

@Test func `nested case projection preserves optional chaining`() {
    let completed: (SendingDomain.Call) -> Bool? = \.update?.complete?.completed
    #expect(completed(.update.complete(1, true)) == true)
    #expect(completed(.update.complete(1, false)) == false)
    #expect(completed(.update(1)) == nil)
    #expect(completed(.delete(1)) == nil)
}

@Interface private struct ProjectionCollision: ProjectionCollision.Interface {
    protocol Interface { func callAsFunction(_ run: Int) }
}

@Test func `input forwarding and case extraction can share a name`() {
    let call = ProjectionCollision.Call.run(7)
    let input: (ProjectionCollision.Call) -> Int = \.run
    let application: (ProjectionCollision.Call) -> ProjectionCollision.Run.Application? = \.run
    #expect(input(call) == 7)
    #expect(application(call)?.input.run == 7)
}

// Capabilities are declared using Swift protocols at the point of use.
extension SendingUpdate.Run.Input: Hashable, Sendable {}
extension SendingComplete.Run.Input: Hashable, Sendable {}
extension SendingDelete.Run.Input: Hashable, Sendable {}
extension NamedDomain.Root.Run.Input: Hashable, Sendable {}
extension ProjectionCollision.Run.Input: Hashable, Sendable {}
