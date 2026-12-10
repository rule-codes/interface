public import Interface

extension Interface.Walk {
    public enum Error: Swift.Error, Sendable, Equatable {
        case cycle
        case items
        case pages
    }
}
