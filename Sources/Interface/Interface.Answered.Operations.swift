extension Interface.Answered {
    public protocol Operations {
        associatedtype Owner: Interface.Structured
        associatedtype Functions

        static func functions<Answer: Interface.Answer>(
            answering answer: Answer,
            at path: Interface.Path<Answer.Root, Owner>
        ) -> Functions
    }
}

extension Interface.Empty: Interface.Answered.Operations where Owner: Interface.Structured {
    public typealias Functions = Void

    public static func functions<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Owner>
    ) {}
}

extension Interface.Cons: Interface.Answered.Operations
where Head: Interface.Operation.Answerable, Tail: Interface.Answered.Operations, Tail.Owner == Head.Owner {
    public typealias Owner = Head.Owner
    public typealias Functions = (Head.Function, Tail.Functions)

    public static func functions<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Head.Owner>
    ) -> (Head.Function, Tail.Functions) {
        (Head.function(answering: answer, at: path), Tail.functions(answering: answer, at: path))
    }
}
