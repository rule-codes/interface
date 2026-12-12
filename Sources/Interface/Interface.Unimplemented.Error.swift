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
        let line = "\(location.line)"
        let column = "\(location.column)"
        var text = ""
        text.reserveCapacity(
            interface.utf8.count + operation.utf8.count + location.file.id.utf8.count
                + line.utf8.count + column.utf8.count + 35
        )
        text += interface
        text += "."
        text += operation
        text += " is not implemented (created at "
        text += location.file.id
        text += ":"
        text += line
        text += ":"
        text += column
        text += ")"
        return text
    }
}
