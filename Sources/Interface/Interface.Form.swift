extension Interface {
    /// What a closure of an interface receives.
    public enum Form: Sendable {
        /// The operation's `Input`, one owned value. Each operation is a symbol and a call is data (`Call`).
        case reified
        /// The declared parameters with their ownership, so an operation can borrow and mutate. No symbols and no `Call`.
        case direct
    }
}
