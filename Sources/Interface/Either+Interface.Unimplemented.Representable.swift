public import Either

extension Either: Interface.Unimplemented.Representable
where Left: Swift.Error, Right: Interface.Unimplemented.Representable {
    public static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self {
        .right(.unimplemented(error))
    }
}
