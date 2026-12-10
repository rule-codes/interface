extension Interface {
    public struct Path<Root: Interface.Structured, Leaf: Interface.Structured>: Sendable {
        public let names: [String]

        @usableFromInline
        internal let project: @Sendable (Root) -> Leaf

        @usableFromInline
        internal let inject: @Sendable (consuming Leaf.Call) -> Root.Call

        @usableFromInline
        internal init(
            names: [String],
            project: @escaping @Sendable (Root) -> Leaf,
            inject: @escaping @Sendable (consuming Leaf.Call) -> Root.Call
        ) {
            self.names = names
            self.project = project
            self.inject = inject
        }
    }
}

extension Interface.Path where Root == Leaf {
    @inlinable
    public static var root: Self {
        Self(names: [], project: { $0 }, inject: { $0 })
    }
}

extension Interface.Path {
    @inlinable
    public func appending<Member: Interface.Member>(
        _ member: Member.Type
    ) -> Interface.Path<Root, Member.Value> where Member.Owner == Leaf {
        let project = self.project
        let inject = self.inject
        return Interface.Path<Root, Member.Value>(
            names: names + [Member.name],
            project: { project($0)[keyPath: Member.path] },
            inject: { inject(Member.call($0)) }
        )
    }

    @inlinable
    public func child(of root: Root) -> Leaf {
        project(root)
    }

    @inlinable
    public func call(_ call: consuming Leaf.Call) -> Root.Call {
        inject(call)
    }

    @inlinable
    public func call<O: Interface.Operation.Declared>(
        _ operation: O.Type,
        _ input: consuming O.Input
    ) -> Root.Call where O.Owner == Leaf {
        inject(O.call(input))
    }
}
