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
