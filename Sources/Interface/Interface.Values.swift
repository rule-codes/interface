extension Interface {
    public struct Values<First, Rest> {
        public let first: First
        public let rest: Rest

        @inlinable
        public init(_ first: First, _ rest: Rest) {
            self.first = first
            self.rest = rest
        }
    }
}

extension Interface.Values: Swift.Sendable where First: Swift.Sendable, Rest: Swift.Sendable {}
extension Interface.Values: Swift.Equatable where First: Swift.Equatable, Rest: Swift.Equatable {}
extension Interface.Values: Swift.Hashable where First: Swift.Hashable, Rest: Swift.Hashable {}
