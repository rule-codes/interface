# interface

Use this package when a dependency's surface is a set of operations and child dependencies that callers invoke directly, and that a test, a log or a transport also needs as data: a call value to send or record, and a product of implementations in which one coordinate is replaced.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Forms

- `@Interface` gives a call that is generic in what each case holds, so that it can also carry inputs that are not copied. Its compile time grows faster than the number of operations and children: 80 children took 107 s to compile where 40 took 11 s (Swift 6.4.4, Linux, debug).
- `@Interface(.concrete, inputConformances: ["Swift.Hashable", "Swift.Sendable"])` gives the same call as one concrete enum. Every input, and the call of every child, is then `Copyable`, `Hashable` and `Sendable`. The same 80 children took 10 s. Its operations and children stand behind one copy-on-write reference, so the value has the size of a pointer, however many there are; making or changing one allocates once per interface.
- `@Interface(.direct)` gives closures that take the declared parameters, without a call.

## Offered operations

`Structure` is the table of every operation and child of an interface, and an implementation is made from it. `Structure.Offered` is the table a reader of the interface, such as a server of tools or a command line, goes through. It is `Structure` unless the interface states another, which leaves out what such a reader cannot call:

```swift
extension Files.Structure {
    typealias Offered = Interface::Interface.Offer<Interface::Interface.Cons<Files.Get, Interface::Interface.Empty<Files>>, Members>
}
```

## Replacing one operation

`Interface.Replaced`, of `Interface Test Support`, is an implementation in which one operation answers otherwise; the others and the children answer as before:

```swift
let down = Files(answering: Interface.Replaced(files, Files.Get.self) { _ throws(Files.Failure) in throw .unreachable })
```

## Limits

- A struct that is to be `Sendable` says so in its own declaration, so that its closures are stored as `@Sendable`. A conformance in an extension, or one inherited from the protocol, is not seen, and the compiler then reports that `product` is not `Sendable`.
- An interface with an `async` operation needs the upcoming feature `NonisolatedNonsendingByDefault`. `@Interface(.direct)` does not.
- A signature writes a type that has the name of a generated member, such as `Model`, `Product` or `Call`, with its module or enclosing type.
- A struct under a global actor is refused; isolate the closures instead.

## Install

- `.package(url: "https://github.com/rule-codes/interface", branch: "main")`
- `.product(name: "Interface", package: "interface")`
- `.product(name: "Interface Test Support", package: "interface")`
- `.product(name: "Interface Answers", package: "interface")`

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
- `Interface.Empty` (enum)
- `Interface.Empty.Children` (typealias)
- `Interface.Empty.Functions` (typealias)
- `Interface.Empty.Parent` (typealias)
- `Interface.Form` (enum)
- `Interface.Forward` (struct)
- `Interface.List` (enum)
- `Interface.List.Members` (protocol)
- `Interface.List.Operations` (protocol)
- `Interface.Member` (protocol)
- `Interface.Operation` (enum)
- `Interface.Operation.Answerable` (protocol)
- `Interface.Operation.Asynchronous` (protocol)
- `Interface.Operation.Declared` (protocol)
- `Interface.Operation.Synchronous` (protocol)
- `Interface.Path` (struct)
- `Interface.Primary` (protocol)
- `Interface.Structured` (protocol)
- `Interface.Table` (protocol)
- `Interface.Unimplemented` (enum)
- `Interface.Unimplemented.Answer` (struct)
- `Interface.Unimplemented.Carrier` (protocol)
- `Interface.Unimplemented.Error` (struct)

### Interface_Answers

- `Interface.Dry` (struct)
- `Interface.Logged` (struct)
- `Interface.Logged.Entry` (struct)
- `Interface.Logged.Event` (enum)

### Interface_Macro_Plugin

- `Interface` (enum)
- `Interface.Analysis` (struct)
- `Interface.Analysis.Child` (struct)
- `Interface.Form` (enum)
- `Macro` (struct)

### Interface_Test_Support

- `Interface.Cycle` (class)
- `Interface.Cycle.Root` (typealias)
- `Interface.Laws` (enum)
- `Interface.Recorded` (struct)
- `Interface.Recording` (class)
- `Interface.Sequence` (class)
- `Interface.Sequence.Root` (typealias)

## Laws

- `Interface.Laws.alike(_:_:_:)`
- `Interface.Laws.associative(_:_:_:_:)`
- `Interface.Laws.composite(_:then:_:_:at:on:)`
- `Interface.Laws.forward(_:_:at:as:)`
- `Interface.Laws.member(_:_:)`
- `Interface.Laws.path(_:_:_:)`
- `Interface.Laws.recorded(_:_:at:as:)`
- `Interface.Laws.traces(_:_:_:at:on:as:)`
