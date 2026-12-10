extension Interface.Answered {
    public protocol Members {
        associatedtype Parent: Interface.Structured
        associatedtype Children

        static func children<Answer: Interface.Answer>(
            answering answer: Answer,
            at path: Interface.Path<Answer.Root, Parent>
        ) -> Children
    }
}

extension Interface.Empty: Interface.Answered.Members where Owner: Interface.Structured {
    public typealias Parent = Owner
    public typealias Children = Void

    public static func children<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Owner>
    ) {}
}

extension Interface.Cons: Interface.Answered.Members
where
    Head: Interface.Member,
    Head.Value.Structure.Operations: Interface.Answered.Operations,
    Head.Value.Structure.Operations.Owner == Head.Value,
    Head.Value.Structure.Operations.Functions == Head.Value.Structure.Functions,
    Head.Value.Structure.Members: Interface.Answered.Members,
    Head.Value.Structure.Members.Parent == Head.Value,
    Head.Value.Structure.Members.Children == Head.Value.Structure.Children,
    Tail: Interface.Answered.Members,
    Tail.Parent == Head.Owner
{
    public typealias Parent = Head.Owner
    public typealias Children = (Head.Value, Tail.Children)

    public static func children<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Head.Owner>
    ) -> (Head.Value, Tail.Children) {
        (Head.Value(answering: answer, at: path.appending(Head.self)), Tail.children(answering: answer, at: path))
    }
}
