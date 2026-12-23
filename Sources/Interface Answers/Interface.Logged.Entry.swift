public import Interface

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
        let outcome: String
        switch event {
        case .called: outcome = " called"
        case .returned: outcome = " returned"

        #if hasFeature(Embedded)
            case .threw: outcome = " threw"
        #else
            case .threw(let error): outcome = " threw \(error)"
        #endif
        }
        var text = ""
        text.reserveCapacity(
            interface.reduce(0) { $0 + $1.utf8.count + 1 } + operation.utf8.count + outcome.utf8.count
        )
        for name in interface {
            text += name
            text += "."
        }
        text += operation
        text += outcome
        return text
    }
}
