extension Interface {
    public protocol Structured: SendableMetatype {
        associatedtype Call: ~Copyable
        associatedtype Structure: Interface.Table where Structure.Owner == Self

        init(functions: Structure.Functions, children: Structure.Children)
    }
}

extension Interface.Structured {
    public init<Answer: Interface.Answer>(answering answer: Answer)
    where
        Answer.Root == Self,
        Structure.Operations: Interface.Answered.Operations,
        Structure.Operations.Owner == Self,
        Structure.Operations.Functions == Structure.Functions,
        Structure.Members: Interface.Answered.Members,
        Structure.Members.Parent == Self,
        Structure.Members.Children == Structure.Children
    {
        self.init(answering: answer, at: .root)
    }

    public init<Answer: Interface.Answer>(answering answer: Answer, at path: Interface.Path<Answer.Root, Self>)
    where
        Structure.Operations: Interface.Answered.Operations,
        Structure.Operations.Owner == Self,
        Structure.Operations.Functions == Structure.Functions,
        Structure.Members: Interface.Answered.Members,
        Structure.Members.Parent == Self,
        Structure.Members.Children == Structure.Children
    {
        self.init(
            functions: Structure.Operations.functions(answering: answer, at: path),
            children: Structure.Members.children(answering: answer, at: path)
        )
    }
}
