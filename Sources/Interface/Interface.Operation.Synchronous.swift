extension Interface.Operation {
    public protocol Synchronous: Answerable where Input: Copyable {
        static func function(_ body: @escaping @Sendable (Input) throws(Failure) -> Output) -> Function

        static func run(_ owner: Owner, _ input: Input) throws(Failure) -> Output
    }
}

extension Interface.Operation.Synchronous {
    public static func function<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Owner>
    ) -> Function {
        function { (input: Input) throws(Failure) -> Output in
            try answer.answer(Self.self, input, at: path)
        }
    }
}
