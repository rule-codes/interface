extension Interface.Operation {
    public protocol Answerable: Declared {
        static func function<Answer: Interface.Answer>(
            answering answer: Answer,
            at path: Interface.Path<Answer.Root, Owner>
        ) -> Function
    }
}
