public import Interface
public import Operation

extension Interface {
    public enum Laws {}
}

extension Interface.Laws {
    @inlinable
    public static func result<O: Interface.Operation.Declared>(
        of _: O.Type,
        _ input: O.Input,
        on owner: O.Owner
    ) async -> Result<O.Output, O.Failure>
    where O.Input: Copyable, O.Output: Copyable {
        do throws(O.Failure) {
            return .success(try await O.run(owner, input))
        } catch {
            return .failure(error)
        }
    }

    @inlinable
    public static func calls<Base: Interface.Structured & Sendable, Upper: Interface.Structured, O: Interface.Operation.Declared>(
        of map: (Base) -> Upper,
        _: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Upper, O.Owner>,
        on base: Base
    ) async -> [Base.Call]
    where
        Base.Call: Copyable & Sendable,
        Base.Structure.Operations: Interface.Answered.Operations,
        Base.Structure.Members: Interface.Answered.Members,
        O.Input: Copyable,
        O.Output: Copyable
    {
        let recording = Interface.Recording<Base.Call>()
        let upper = map(Base(answering: Interface.Recorded(base, in: recording)))
        _ = await result(of: O.self, input, on: path.child(of: upper))
        return recording.calls
    }
}

extension Interface.Laws {
    @inlinable
    public static func member<Member: Interface.Member>(_: Member.Type = Member.self, _ call: Member.Value.Call) -> Bool
    where Member.Value.Call: Copyable & Equatable, Member.Owner.Call: Copyable {
        Member.calls.extract(Member.calls.embed(call)) == call
            && Interface.Path<Member.Owner, Member.Owner>.root.appending(Member.self).names == [Member.name]
    }

    @inlinable
    public static func path<Root: Interface.Structured, O: Interface.Operation.Declared>(
        _ path: Interface.Path<Root, O.Owner>,
        _: O.Type,
        _ input: O.Input
    ) -> Bool
    where Root.Call: Copyable, O.Input: Copyable & Equatable {
        path.input(of: O.self, from: path.call(O.self, input)) == input
            && Interface.Path<Root, Root>.root.appending(path).names == path.names
            && path.appending(.root).names == path.names
    }

    @inlinable
    public static func associative<Root: Interface.Structured, Middle: Interface.Structured, O: Interface.Operation.Declared>(
        _ first: Interface.Path<Root, Middle>,
        _ second: Interface.Path<Middle, O.Owner>,
        _: O.Type,
        _ input: O.Input
    ) -> Bool
    where Root.Call: Copyable & Equatable, O.Input: Copyable & Equatable {
        let left = first.appending(second).appending(Interface.Path<O.Owner, O.Owner>.root)
        let right = first.appending(second.appending(Interface.Path<O.Owner, O.Owner>.root))
        return left.names == right.names
            && left.call(O.self, input) == right.call(O.self, input)
            && left.input(of: O.self, from: right.call(O.self, input)) == input
    }

    @inlinable
    public static func forward<Root: Interface.Structured & Sendable, O: Interface.Operation.Declared>(
        _: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>,
        as base: Root
    ) async -> Bool
    where
        Root.Structure.Operations: Interface.Answered.Operations,
        Root.Structure.Members: Interface.Answered.Members,
        O.Input: Copyable,
        O.Output: Copyable & Equatable,
        O.Failure: Equatable
    {
        let derived = Root(answering: Interface.Forward(base))
        let direct = await result(of: O.self, input, on: path.child(of: base))
        let forwarded = await result(of: O.self, input, on: path.child(of: derived))
        return direct == forwarded
    }

    @inlinable
    public static func recorded<Root: Interface.Structured & Sendable, O: Interface.Operation.Declared>(
        _: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Root, O.Owner>,
        as base: Root
    ) async -> Bool
    where
        Root.Call: Copyable & Sendable & Equatable,
        Root.Structure.Operations: Interface.Answered.Operations,
        Root.Structure.Members: Interface.Answered.Members,
        O.Input: Copyable,
        O.Output: Copyable & Equatable,
        O.Failure: Equatable
    {
        let recording = Interface.Recording<Root.Call>()
        let derived = Root(answering: Interface.Recorded(base, in: recording))
        let direct = await result(of: O.self, input, on: path.child(of: base))
        let observed = await result(of: O.self, input, on: path.child(of: derived))
        return direct == observed && recording.calls == [path.call(O.self, input)]
    }

    @inlinable
    public static func traces<Base: Interface.Structured & Sendable, Upper: Interface.Structured, O: Interface.Operation.Declared>(
        _ map: (Base) -> Upper,
        _: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Upper, O.Owner>,
        on base: Base,
        as expected: [Base.Call]
    ) async -> Bool
    where
        Base.Call: Copyable & Sendable & Equatable,
        Base.Structure.Operations: Interface.Answered.Operations,
        Base.Structure.Members: Interface.Answered.Members,
        O.Input: Copyable,
        O.Output: Copyable
    {
        await calls(of: map, O.self, input, at: path, on: base) == expected
    }

    @inlinable
    public static func composite<
        Base: Interface.Structured & Sendable,
        Middle: Interface.Structured & Sendable,
        Upper: Interface.Structured,
        O: Interface.Operation.Declared
    >(
        _ first: (Base) -> Middle,
        then second: (Middle) -> Upper,
        _: O.Type,
        _ input: O.Input,
        at path: Interface.Path<Upper, O.Owner>,
        on base: Base
    ) async -> Bool
    where
        Base.Call: Copyable & Sendable & Equatable,
        Base.Structure.Operations: Interface.Answered.Operations,
        Base.Structure.Members: Interface.Answered.Members,
        Middle.Call: Copyable & Sendable,
        Middle.Structure.Operations: Interface.Answered.Operations,
        Middle.Structure.Members: Interface.Answered.Members,
        O.Input: Copyable,
        O.Output: Copyable
    {
        let whole = Interface.Recording<Base.Call>()
        let middle = Interface.Recording<Middle.Call>()
        let upper = second(
            Middle(
                answering: Interface.Recorded(
                    first(Base(answering: Interface.Recorded(base, in: whole))),
                    in: middle
                )
            )
        )
        _ = await result(of: O.self, input, on: path.child(of: upper))

        let parts = Interface.Recording<Base.Call>()
        let replayed = first(Base(answering: Interface.Recorded(base, in: parts)))
        for call in middle.calls {
            do {
                try await Middle.Call.run(replayed, call)
            } catch {}
        }
        return whole.calls == parts.calls
    }
}
