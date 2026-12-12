public import Optic

extension Interface {
    public struct Path<Root: Interface.Structured, Leaf: Interface.Structured>: Sendable {
        public let names: [String]
        public let value: Optic<Root, Root, Leaf, Leaf>.Lens.Sendable
        public let calls: Optic<Root.Call, Root.Call, Leaf.Call, Leaf.Call>.Prism.Sendable

        @inlinable
        public init(
            names: [String],
            value: Optic<Root, Root, Leaf, Leaf>.Lens.Sendable,
            calls: Optic<Root.Call, Root.Call, Leaf.Call, Leaf.Call>.Prism.Sendable
        ) {
            self.names = names
            self.value = value
            self.calls = calls
        }
    }
}

extension Interface.Path where Root == Leaf {
    @inlinable
    public static var root: Self {
        Self(names: [], value: .identity, calls: .identity)
    }
}

extension Interface.Path {
    @inlinable
    public func appending<Member: Interface.Member>(
        _ member: Member.Type
    ) -> Interface.Path<Root, Member.Value> where Member.Owner == Leaf {
        Interface.Path<Root, Member.Value>(
            names: names + [Member.name],
            value: value.appending(Member.value),
            calls: calls.appending(Member.calls)
        )
    }

    @inlinable
    public func appending<Next>(
        _ next: Interface.Path<Leaf, Next>
    ) -> Interface.Path<Root, Next> {
        Interface.Path<Root, Next>(
            names: names + next.names,
            value: value.appending(next.value),
            calls: calls.appending(next.calls)
        )
    }

    @inlinable
    public func child(of root: Root) -> Leaf {
        value.get(root)
    }

    @inlinable
    public func replacing(_ leaf: Leaf, in root: Root) -> Root {
        value.set(root, leaf)
    }

    @inlinable
    public func call(_ call: consuming Leaf.Call) -> Root.Call {
        calls.embed(call)
    }

    @inlinable
    public func call<O: Interface.Operation.Declared>(
        _ operation: O.Type,
        _ input: consuming O.Input
    ) -> Root.Call where O.Owner == Leaf {
        calls.embed(O.call(input))
    }

    @inlinable
    public func input<O: Interface.Operation.Declared>(
        of operation: O.Type,
        from call: consuming Root.Call
    ) -> O.Input? where O.Owner == Leaf {
        switch calls.extract(call) {
        case .none: nil
        case .some(let call): O.input(from: call)
        }
    }
}
