extension Interface.Unimplemented {

    public protocol Carrier: Swift.Error {

        static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self
    }
}
