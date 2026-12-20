public import Operation

extension Operation.Program {
    @inlinable
    public static func call<Root: Interface.Structured, O: Interface.Operation.Declared>(
        _ path: Interface.Path<Root, O.Owner>,
        _: O.Type,
        _ input: O.Input,
        then next: @escaping (() throws(O.Failure) -> O.Output) -> Self
    ) -> Self
    where Root.Call == Call, O.Input: Copyable, O.Output: Copyable {
        .step(
            Pending(call: path.call(O.self, input)) { root in
                do throws(O.Failure) {
                    let output = try await O.run(path.child(of: root), input)
                    return next { output }
                } catch {
                    return next { () throws(O.Failure) -> O.Output in throw error }
                }
            }
        )
    }

    @inlinable
    public static func call<Root: Interface.Structured, O: Interface.Operation.Declared>(
        _ path: Interface.Path<Root, O.Owner>,
        _ operation: O.Type,
        _ input: O.Input
    ) -> Self
    where Root.Call == Call, O.Input: Copyable, O.Output == Output, O.Failure == Failure {
        .call(path, operation, input) { output in
            do throws(Failure) {
                return .done(try output())
            } catch {
                return .failed(error)
            }
        }
    }
}
