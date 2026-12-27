extension Interface.Answered {
    public protocol Operations: Interface.List.Operations {
        static func functions<Answer: Interface.Answer>(
            answering answer: Answer,
            at path: Interface.Path<Answer.Root, Owner>
        ) -> Functions
    }
}

extension Interface.Empty: Interface.Answered.Operations where Owner: Interface.Structured {
    public static func functions<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Owner>
    ) {}
}

extension Interface.Cons: Interface.Answered.Operations
where Head: Interface.Operation.Answerable, Tail: Interface.Answered.Operations, Tail.Owner == Head.Owner {
    public static func functions<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Head.Owner>
    ) -> Interface.Values<Head.Function, Tail.Functions> {
        .init(Head.function(answering: answer, at: path), Tail.functions(answering: answer, at: path))
    }
}

extension Interface.Join: Interface.Answered.Operations
where Left: Interface.Answered.Operations, Right: Interface.Answered.Operations, Right.Owner == Left.Owner {
    public static func functions<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Left.Owner>
    ) -> Interface.Values<Left.Functions, Right.Functions> {
        .init(Left.functions(answering: answer, at: path), Right.functions(answering: answer, at: path))
    }
}
