public import Interface

extension Interface.Laws {
    @inlinable
    public static func alike<Subject, Failure: Swift.Error & Equatable>(
        _ first: Subject,
        _ second: Subject,
        _ call: (Subject) async throws(Failure) -> Void
    ) async -> Bool {
        await failure(of: call, on: first) == failure(of: call, on: second)
    }

    @inlinable
    internal static func failure<Subject, Failure: Swift.Error>(
        of call: (Subject) async throws(Failure) -> Void,
        on subject: Subject
    ) async -> Failure? {
        do throws(Failure) {
            try await call(subject)
            return nil
        } catch {
            return error
        }
    }
}
