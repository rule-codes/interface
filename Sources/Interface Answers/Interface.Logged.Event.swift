public import Interface

extension Interface.Logged {
    public enum Event: Sendable {
        case called
        case returned
        case threw(any Swift.Error)
    }
}
