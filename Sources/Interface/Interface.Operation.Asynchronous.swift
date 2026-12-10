extension Interface.Operation {
    public protocol Asynchronous: Answerable where Input: Copyable {
        static func function(_ body: @escaping @Sendable (Input) async throws(Failure) -> Output) -> Function
    }
}

extension Interface.Operation.Asynchronous {
    public static func function<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Owner>
    ) -> Function {
        function { (input: Input) async throws(Failure) -> Output in
            try await answer.answer(Self.self, input, at: path)
        }
    }
}
