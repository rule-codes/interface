extension Interface.Unimplemented {

    public protocol Representable: Swift.Error {

        static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self
    }
}
