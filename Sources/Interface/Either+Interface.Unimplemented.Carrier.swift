public import Either

extension Either: Interface.Unimplemented.Carrier
where Left: Swift.Error, Right: Interface.Unimplemented.Carrier {
    public static func unimplemented(_ error: Interface.Unimplemented.Error) -> Self {
        .right(.unimplemented(error))
    }
}
