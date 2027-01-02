public import Interface

extension Interface.Laws {
    @inlinable
    public static func synchronous<Answer: Interface.Answer, O: Interface.Operation.Synchronous>(
        _: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Answer.Root, O.Owner>,
        from answer: Answer
    ) async -> Bool
    where
        Answer.Root.Structure.Operations: Interface.Answered.Operations,
        Answer.Root.Structure.Members: Interface.Answered.Members,
        O.Input: Copyable,
        O.Output: Copyable & Equatable,
        O.Failure: Equatable
    {
        let derived = Answer.Root(answering: answer)
        let observed = await result(of: O.self, input, on: path.child(of: derived))
        let direct: Result<O.Output, O.Failure>
        do throws(O.Failure) {
            direct = .success(try answer.answer(O.self, input, at: path))
        } catch {
            direct = .failure(error)
        }
        return observed == direct
    }

    @inlinable
    public static func asynchronous<Answer: Interface.Answer, O: Interface.Operation.Asynchronous>(
        _: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Answer.Root, O.Owner>,
        from answer: Answer
    ) async -> Bool
    where
        Answer.Root.Structure.Operations: Interface.Answered.Operations,
        Answer.Root.Structure.Members: Interface.Answered.Members,
        O.Input: Copyable,
        O.Output: Copyable & Equatable,
        O.Failure: Equatable
    {
        let derived = Answer.Root(answering: answer)
        let observed = await result(of: O.self, input, on: path.child(of: derived))
        let direct: Result<O.Output, O.Failure>
        do throws(O.Failure) {
            direct = .success(try await answer.answer(O.self, input, at: path))
        } catch {
            direct = .failure(error)
        }
        return observed == direct
    }

    @inlinable
    public static func answerable<Answer: Interface.Answer, O: Interface.Operation.Answerable>(
        _: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Answer.Root, O.Owner>,
        from answer: Answer
    ) async -> Bool
    where
        Answer.Root.Structure.Operations: Interface.Answered.Operations,
        Answer.Root.Structure.Members: Interface.Answered.Members,
        O.Owner.Structure.Operations: Interface.Answered.Operations,
        O.Owner.Structure.Members: Interface.Answered.Members,
        O.Input: Copyable,
        O.Output: Copyable & Equatable,
        O.Failure: Equatable
    {
        let whole = Answer.Root(answering: answer)
        let child = O.Owner(answering: answer, at: path)
        let below = await result(of: O.self, input, on: path.child(of: whole))
        let alone = await result(of: O.self, input, on: child)
        return below == alone
    }
}

extension Interface.Laws {
    @inlinable
    public static func primary<Subject: Interface.Primary>(_: Subject.Type, _ input: Subject.Primary.Input) -> Bool
    where Subject.Primary.Input: Copyable & Equatable {
        Subject.Primary.input(from: Subject.Primary.call(input)) == input
    }

    @inlinable
    public static func carried<Failure: Interface.Unimplemented.Carrier & Equatable>(
        _: Failure.Type,
        _ first: Interface.Unimplemented.Error,
        _ second: Interface.Unimplemented.Error
    ) -> Bool {
        Failure.unimplemented(first) == Failure.unimplemented(first)
            && (first.operation == second.operation) == (Failure.unimplemented(first) == Failure.unimplemented(second))
    }
}
