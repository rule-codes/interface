extension Interface.Logged {
    public struct Entry: Sendable {
        public let interface: [String]
        public let operation: String
        public let event: Event

        @inlinable
        public init(interface: [String], operation: String, event: Event) {
            self.interface = interface
            self.operation = operation
            self.event = event
        }
    }
}

extension Interface.Logged.Entry: CustomStringConvertible {
    public var description: String {
        let name = (interface + [operation]).joined(separator: ".")
        switch event {
        case .called: return "\(name) called"
        case .returned: return "\(name) returned"
        case .threw(let error): return "\(name) threw \(error)"
        }
    }
}
