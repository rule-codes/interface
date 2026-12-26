public import Operation

extension Interface {
    public protocol Structured: SendableMetatype {
        associatedtype Call: ~Copyable, Operation::Operation.Coproduct where Call.Owner == Self
        associatedtype Structure: Interface.Table where Structure.Owner == Self
        associatedtype Offered: Interface.Table = Structure where Offered.Owner == Self

        init(functions: Structure.Operations.Functions, children: Structure.Members.Children)
    }
}

extension Interface.Structured {
    public init<Answer: Interface.Answer>(answering answer: Answer)
    where
        Answer.Root == Self,
        Structure.Operations: Interface.Answered.Operations,
        Structure.Members: Interface.Answered.Members
    {
        self.init(answering: answer, at: .root)
    }

    public init<Answer: Interface.Answer>(answering answer: Answer, at path: Interface.Path<Answer.Root, Self>)
    where
        Structure.Operations: Interface.Answered.Operations,
        Structure.Members: Interface.Answered.Members
    {
        self.init(
            functions: Structure.Operations.functions(answering: answer, at: path),
            children: Structure.Members.children(answering: answer, at: path)
        )
    }
}
