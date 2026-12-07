public import Source

extension Interface.Unimplemented {

    public struct Error: Swift.Error, Sendable, Hashable {

        public let interface: String

        public let operation: String

        public let location: Source.Location

        @inlinable
        public init(interface: String, operation: String, location: Source.Location) {
            self.interface = interface
            self.operation = operation
            self.location = location
        }
    }
}

extension Interface.Unimplemented.Error: CustomStringConvertible {
    public var description: String {
        "\(interface).\(operation) is not implemented (created at \(location))"
    }
}
