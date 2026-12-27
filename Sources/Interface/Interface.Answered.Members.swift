extension Interface.Answered {
    public protocol Members: Interface.List.Members {
        static func children<Answer: Interface.Answer>(
            answering answer: Answer,
            at path: Interface.Path<Answer.Root, Parent>
        ) -> Children
    }
}

extension Interface.Empty: Interface.Answered.Members where Owner: Interface.Structured {
    public static func children<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Owner>
    ) {}
}

extension Interface.Cons: Interface.Answered.Members
where
    Head: Interface.Member,
    Head.Value.Structure.Operations: Interface.Answered.Operations,
    Head.Value.Structure.Members: Interface.Answered.Members,
    Tail: Interface.Answered.Members,
    Tail.Parent == Head.Owner
{
    public static func children<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Head.Owner>
    ) -> Interface.Values<Head.Value, Tail.Children> {
        .init(Head.Value(answering: answer, at: path.appending(Head.self)), Tail.children(answering: answer, at: path))
    }
}

extension Interface.Join: Interface.Answered.Members
where Left: Interface.Answered.Members, Right: Interface.Answered.Members, Right.Parent == Left.Parent {
    public static func children<Answer: Interface.Answer>(
        answering answer: Answer,
        at path: Interface.Path<Answer.Root, Left.Parent>
    ) -> Interface.Values<Left.Children, Right.Children> {
        .init(Left.children(answering: answer, at: path), Right.children(answering: answer, at: path))
    }
}
