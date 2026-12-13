# interface

Use this package when a dependency's surface is a set of operations and child dependencies that callers invoke directly, and that a test, a log or a transport also needs as data: a call value to send or record, and a product of implementations in which one coordinate is replaced.

Class: atom.

## Products

- `Interface` (library)
- `Interface Test Support` (library)
- `Interface Answers` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Interface

- `Interface` (enum)
- `Interface(_:inputConformances:inputAttributes:)` (macro)
- `Interface.Answer` (protocol)
- `Interface.Answered` (enum)
- `Interface.Answered.Members` (protocol)
- `Interface.Answered.Operations` (protocol)
- `Interface.Cons` (enum)
- `Interface.Cons.Children` (typealias)
- `Interface.Cons.Functions` (typealias)
- `Interface.Cons.Owner` (typealias)
- `Interface.Cons.Parent` (typealias)
- `Interface.Dry` (struct)
- `Interface.Empty` (enum)
- `Interface.Empty.Children` (typealias)
- `Interface.Empty.Functions` (typealias)
- `Interface.Empty.Parent` (typealias)
- `Interface.Form` (enum)
- `Interface.Logged` (struct)
- `Interface.Logged.Entry` (struct)
- `Interface.Logged.Event` (enum)
- `Interface.Member` (protocol)
- `Interface.Operation` (enum)
- `Interface.Operation.Answerable` (protocol)
- `Interface.Operation.Asynchronous` (protocol)
- `Interface.Operation.Declared` (protocol)
- `Interface.Operation.Return` (enum)
- `Interface.Operation.Return.Nothing` (enum)
- `Interface.Operation.Return.Value` (enum)
- `Interface.Operation.Synchronous` (protocol)
- `Interface.Path` (struct)
- `Interface.Primary` (protocol)
- `Interface.Structured` (protocol)
- `Interface.Table` (protocol)
- `Interface.Unimplemented` (enum)
- `Interface.Unimplemented.Error` (struct)
- `Interface.Unimplemented.Representable` (protocol)

### Interface_Macro_Plugin

- `Macro` (struct)

### Interface_Test_Support

- `Interface.Cycle` (class)
- `Interface.Cycle.Root` (typealias)
- `Interface.Recorded` (struct)
- `Interface.Recording` (class)
- `Interface.Sequence` (class)
- `Interface.Sequence.Root` (typealias)

### Interface_Walk

- `Interface.Page` (protocol)
- `Interface.Walk` (enum)
- `Interface.Walk.Error` (enum)
- `Interface.Walk.Limit` (struct)

## Laws

- `Interface.Laws.composite(_:then:_:_:at:on:)`
- `Interface.Laws.forward(_:_:at:as:)`
- `Interface.Laws.member(_:_:)`
- `Interface.Laws.path(_:_:_:)`
- `Interface.Laws.recorded(_:_:at:as:)`
- `Interface.Laws.traces(_:_:_:at:on:as:)`
- `@Interface` states its form, for the whole interface. In the plain form, `.reified`, an operation's closure receives its `Input`, whose members are the declared parameters by name (`$0.id`), and the laws below about symbols, `Call` and `Structure` hold.
- In the form `@Interface(.direct)` a closure takes the declared parameters with their ownership, so an operation can borrow a noncopyable value or a span and mutate an `inout` value. The struct gets its implementation product, the two initializers, the child accessors and one method per operation, and nothing else: no symbols, no `Call`, no `Structure`, no answer, and no `inputConformances` or `inputAttributes`. An unlabelled `callAsFunction` is the unlabelled parameter of the initializer.
- The plain form refuses an operation whose input cannot be an owned value, and names it: an `inout` parameter and a standard library span written with its module (`Swift.Span`) by the macro, a borrowed noncopyable value and any other nonescapable type by the compiler, in the operation's `Input`. A plain interface cannot hold a direct child, whose calls are not data; a direct interface holds children of either form.
- No form generates an unimplemented value. `Interface.Unimplemented.Error` names an interface, an operation and where the value was made, and a failure that is `Interface.Unimplemented.Carrier` can carry it. `Interface Test Support` holds the test doubles `Interface.Recording`, `Interface.Sequence` and `Interface.Cycle`, for one value and for a whole interface.
- Each operation of a plain interface is an `Interface.Operation.Declared`: `name` is the requirement's name, and the symbol's for an overloaded or primary one (`Orders.PlaceRush.name == "placeRush"`), without backticks; `Function` is the type of the closure the interface stores; `Returned` is `Operation.Return.Nothing` of the operation package when the requirement returns nothing (written without a return type, or as `Void` or `()`) and `Operation.Return.Value<Output>` otherwise, so a fold in another package tells the two apart by a constraint on `Returned`; `input(from:)` gives the operation's input when a call of the interface is that operation, and `nil` when it is another, and `application` is the two as one sendable prism. The name, the return and the synchronous run are the operation package's `Operation.Named`, `Operation.Returning` and `Operation.Synchronous`.
- An operation whose input is copyable is also `Interface.Operation.Synchronous` or `Interface.Operation.Asynchronous`, as it is declared without or with `async`, and `function(_:)` makes its stored closure from a function with exactly its effects and its typed failure. An operation with a `consuming` parameter is `Declared` alone.
- `Store.Structure` is an `Interface.Table`. `Operations` lists the operation symbols and `Members` the child coordinates, each in declaration order, as `Interface.Cons<First, Interface.Cons<Second, Interface.Empty<Store>>>`; the lists are an `Interface.List.Operations` and an `Interface.List.Members`, whose `Functions` and `Children` are the stored closures and the child values in the same orders, as `(First, (Second, Void))`. A reader in another package folds over a list by extending `Interface.Cons` and `Interface.Empty` with a protocol that refines the list's protocol and states only the constraint on its head, and `init(functions:children:)` builds the interface from what its folds give. `Table Tests` in `Answer Tests.swift` is the worked example.
- `Store(answering: answer)` builds a whole interface from one `Interface.Answer`: every operation, at any depth, is one of the answer's two functions, the one for operations without `async` or the one for operations with it. It exists when every operation in the interface and in its children has a copyable input, and the interface is `Sendable` when the answer wraps an implementation. An answer keeps each operation's declared effects and typed failure; it cannot make an operation without `async` suspend.
- For a whole interface, `Interface.Recorded(base, in: recording)` records each call as the root's call, before the call runs on `base`, a failing call included; it needs a `Call` that is copyable and `Sendable`. `Interface.Sequence` and `Interface.Cycle` of implementations are answers: each call of any operation runs on the next implementation, and a sequence stays at its last one while a cycle starts again.
- A child coordinate is an `Interface.Member`: `value` is a sendable lens from the owner to the child and `calls` a sendable prism from the owner's calls to the child's. An `Interface.Path` is their composite from a root to an interface at any depth: `.root` is the identity, `appending` composes, `child(of:)` reads the interface, `call` lifts a call and `input(of:from:)` gives a call's input back.
- `Interface.Forward(base)` is the identity answer: an interface built from it answers as `base`. `Interface Answers` holds the answers `Interface.Logged` and `Interface.Dry`.
- One interface served over another is a function from an implementation of the base to an implementation of the upper one. Its laws are stated on the calls of the base that one upper call runs: `Interface.Laws.traces` compares them with the calls the program names, and `Interface.Laws.composite` checks that the calls of two maps in sequence are the calls of the first map for each call of the second.
- The paged walk is in the operation package, in `Operation Walk`.
- Calling an operation directly, running its `Application` on an implementation, and eliminating its `Call` run the same closure once, with the same input. Running an `Application` or dispatching a `Call` is `async throws`; a direct call keeps the declared effects exactly, typed failure included.
- A child's calls are reached by injection (`store(.log.append("…"))`), and dispatching one runs exactly one leaf operation, in the child the injection names.
- A noncopyable result survives typed execution.
- An unlabelled `callAsFunction` requirement is the interface's `Interface.Primary` operation, and its input is also named `Request`.
- A product of children implies no preferred implementation of any child. Defaults belong in an initializer the domain writes, choosing each child's implementation.
- An operation's input conforms to nothing beyond what Swift infers unless asked: `inputConformances` names protocols for every input, and `inputAttributes` attaches derivations such as `"@Finite"` or `"@Representable"`, which finite and functor implement and check. Two spellings of one input type never select different behaviour. `@Operations` is never nested inside an `@Interface`.
- The fallback for an operation a test does not expect to be called, `Interface.Unimplemented.value(output:failure:operation:)`, is not in this package: it is in `Environment Interface` of the environment package, behind that package's trait `Interface`.
- The interface protocol is nested in the struct and named in its conformance list because macro expansion requires it, not because the domain does. `_Embeddings` is the hook `@Interface` emits for child injections and is never written by hand.
