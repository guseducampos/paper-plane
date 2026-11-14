# EngineResolve

The stage that decides what a program means. It settles every name, type and overload, and refuses anything it cannot match exactly. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

`resolve(_:)` takes a `ParsedSource` and returns a `Resolution`: a `ResolvedProgram` from `EngineIR`, or diagnostics. A program is only returned when there are no diagnostics.

## How it works

```mermaid
flowchart TD
    tree["Syntax tree"] --> names["Declare struct and enum names"]
    names --> shapes["Resolve fields and enum payloads"]
    shapes --> layouts["Reject types that contain themselves"]
    layouts --> signatures["Declare function signatures"]
    signatures --> defaults["Resolve field defaults"]
    defaults --> top["Resolve top-level statements"]
    top --> bodies["Resolve function bodies<br/>each init runs InitializationFlow"]
    bodies --> result["ResolvedProgram or diagnostics"]
```

Declarations come first so that code can refer to types and functions declared later in the file. Function bodies come last, because they may read top-level variables whose types are only known after the top level is resolved.

### Types

`TypeSolver` is a small unifier. Expressions are checked in both directions: an expected type flows down into literals, implicit members and closures, and inferred types flow back up through type variables. Literals get their own variable kinds, so `1 + 2.5` becomes `Double`. Literals still undecided at the end of a statement fall back to `Int` or `Double`.

Some checks must wait until types are final, such as whether `+` applies. These are queued as `DeferredCheck` values and run at the end of the statement.

### Overloads

When several functions match by label, each is tried speculatively. A trial records its bindings on a trail, then rolls them back and removes any diagnostics it produced. Viable candidates are scored, preferring default literal types and fewer optional promotions. A tie is an `ambiguous` diagnostic. A budget bounds the total number of trials.

### Views

With `import SwiftUI`, a struct can conform to `View`. Its `var body: some View` is resolved by `ResolveViews.swift`, which accepts view expressions and `let` declarations, and checks each call against the generated API table in `Generated/SwiftUIAPI.swift`.

Overloads are matched by labels and argument kinds. If an unsupported generic overload could also fit, the call is rejected, because Swift might choose it instead. Ties go to the overload with fewer parameters, as in Swift. `Text` receivers try `Text` methods before `View` methods, and a method declared on another concrete view type, such as `Color.opacity`, is rejected on that receiver rather than treated as the `View` method. The type `some View` exists only as the result of `body`. Views cannot be stored or passed around yet, because Swift gives each one a different concrete type that the engine does not model.

String arguments follow Swift's overloads: a direct string literal prefers a `LocalizedStringKey` parameter, while a variable, a member, or a call of a named function uses the `String` one. Forms where Swift's choice is hard to match, such as `Text(isOn ? "a" : "b")`, are rejected. A `struct ContentView: View` also gets a generated `rootView` function, which the host calls to build the tree.

A global named like a `View` member, such as a function called `tag`, or like `@State` storage such as `_count`, is rejected when used inside a view, because Swift would resolve that name to the member. A default value on any struct cannot use that struct's own members. A local function's default value cannot use any variable, call a local function or contain a closure that captures one, and another function's default cannot use a local, because a default is emitted inline in each caller, which does not hold the enclosing function's variables. `Generated/SwiftUIAPI.swift` lists the `View` member names. Names of `View` members declared by Charts, such as `chartLegend`, count only when the program imports Charts.

Value arguments such as `.title` or `Font.title` are matched against the generated `swiftUIValues` table and compile to an index, which the bridge turns back into the real value. A computed value for a parameter of type `Font`, `Color` or `Angle`, or a style parameter, such as `.system(size: 20, weight: .bold)`, `.title.bold()` or `Color.red.opacity(0.5)`, is resolved against the generated value entries with the same overload matching as views, and becomes a value node. Scoring tries it with every change rolled back, and caches each result per syntax node and rule, so nested values such as `Color(Color(...))` are resolved a bounded number of times instead of twice per level. Each link of a value chain counts toward the view depth limit. In a style position its chain must start from a color, so `.red.opacity(0.5)` is a `Color`. For `tint`'s optional generic it must be written `Color.x`, as Swift only finds the implicit form through the `Color?` overload. A `let` in a view builder is declared in order: the builder becomes a statements expression that declares each `let` and appends each view to the children array as it goes, so evaluation order is kept. `body` and `@ViewBuilder` helpers may declare `let`s before or after their single root view. Each binding of a `let` is typed and checked on its own, before the next binding and the next view, as Swift checks each pattern binding, so `let a = 1, b = a + 0.5` is rejected. A failed `let` drops its pending checks. `$name` skips local names and reads the view's `@State`, so a builder `let` that shadows a state name leaves its binding intact. A computed property or method of a view struct whose type is `some View` is a view helper, resolved like `body`. Without `@ViewBuilder` it must be one view expression, or `return` of one, because Swift reads an `if` there as an `if` expression, whose identity the engine does not model. With `@ViewBuilder` it may use `if` and `switch`. A helper is called only in a view builder, as `header`, `self.header` or `row(item)`, and each call gets its own view scope, so the stateful children of two calls keep separate state, as at two positions in Swift. A helper that reaches itself, directly or through other helpers, is rejected, as Swift rejects an opaque type defined through itself; recursion belongs in a child view struct. Closures, including those passed to a helper, cannot read helpers. `map`, `filter`, `reduce`, `contains(where:)`, `first(where:)` and `allSatisfy` on an array are lowered, in `ResolveCollections.swift`, to a loop over a copy of the array that calls the closure once per element in order and stops where Swift's version stops, so side effects in the closure happen in the same order. `compactMap`, `forEach`, `firstIndex(where:)`, `firstIndex(of:)`, `joined(separator:)`, `max`, `min` and `removeAll(where:)` are lowered the same way. `max` and `min` follow the standard library's loop, so of equal elements `max(by:)` and `min(by:)` keep the first. `sorted` is a port of the standard library's sort, in `ResolveSorting.swift`: insertion sort up to the minimum run length, then runs found, extended and merged by the same rules, so it calls the closure the same number of times, in the same order, and gives the same result even for an ordering that is not strict weak, such as `<` with NaN. `reduce` takes `+`, `-`, `*` or `/`, and `sorted(by:)`, `max(by:)` and `min(by:)` take `<`, `>`, `<=` or `>=`, as an operator, which becomes the operation itself. `removeAll(where:)` evaluates its argument first, then assigns the kept elements back, so it is limited to an array that is a variable or a chain of fields, whose place has no index to evaluate twice. A closure literal that captures that array is rejected with `overlappingAccess`, as Swift rejects the overlapping access. Its assignment counts as a mutation, so inside an optional chain it writes through to the original place. `insert(_:at:)`, `remove(at:)`, `removeFirst()` and `removeAll()` are builtins that change the array in place. Labeled trailing closures follow the first trailing closure and match their parameters by label, as in `Button { } label: { }`. An action parameter also takes any `() -> Void` value, such as a global function or a method of the view. A non-mutating method of an immutable `self` used as a value becomes a closure that captures `self` and forwards its parameters, which behaves as Swift's method value does because `self` is a value that cannot change. A color written as a view, such as `Color.blue` or `Color.red.opacity(0.4)`, is resolved as a computed `Color` and wrapped in a color view node, API -9, which the bridge draws as that color. So `opacity` there is `Color`'s own, as Swift picks it, and later `View` modifiers apply to the color view. A shape receiver, such as `Circle()` or `RoundedRectangle(cornerRadius: 8)`, takes the `Shape` methods, and `InsettableShape` ones when it is insettable, instead of the `View` ones, as Swift picks the more specific member. A `.shape` parameter takes a shape initializer call, tried with every change rolled back, or a static shape member such as `.rect(cornerRadius: 8)` or `.capsule`, resolved against the generated static members of every shape type. An `.insettableShape` parameter takes the same when the shape is insettable, and scores above the plain `Shape` overload, as Swift picks the more specific one. A modifier the generator leaves out for safety, such as `keyboardShortcut`, gets a diagnostic that says so. A numeric parameter takes an untyped literal expression, such as `flag ? 0.08 : 0.15`, and gives it the parameter's type. A literal `.infinity`, `CGFloat.infinity` or `Double.infinity` is accepted only for `frame`'s `maxWidth` and `maxHeight`, and becomes a marker view the bridge reads as infinity, because the VM refuses view numbers beyond ±1e9. A ternary of values, such as `flag ? .red : .blue`, compiles to a ternary of indexes. For a `ShapeStyle` parameter its branches must share one style type, as Swift requires, read from the generated `swiftUIShapeStyleTypes`. A branch written `Color.x` makes it `Color`, and otherwise the leftmost branch with a known style type decides. Every branch must then be a member of that type, so `flag ? .red : .secondary` is two colors, `Color.red` and `Color.secondary`, and `flag ? .red : .accentColor` works, while `flag ? .secondary : .red` is rejected, as `swiftc` rejects it. A style parameter, such as `buttonStyle`'s, takes only an implicit member from the protocol's static styles, such as `.borderedProminent`, and compiles to its index. A ternary of styles is rejected, as Swift rejects branches of two style types, and so is an instance such as `BorderedButtonStyle()`. Disfavored overloads are ignored when another overload fits, as in Swift. `Color`, `Font` and `Angle` are also ordinary types, `TypeRef.swiftUIValue`, so a program can store one in a property, a local, an array or `@State`, pass it as a parameter and return it. An expression whose chain starts from one of those type names, such as `Color.orange.opacity(0.8)`, or from an implicit member where that type is expected, such as `return .green` in a `var color: Color`, is resolved as a computed value. A static member becomes a static value node, API -11, holding its index, so every value of the type is a view node at run time and the bridge reads both forms the same way. A method on a value that is not written from the type name, such as `tint.opacity(0.15)`, takes the receiver as an argument of the same value entry. A value argument accepts such an expression when its type matches the parameter, and a `Color` matches style parameters too. A `Color` expression in a view builder, such as `swatch`, `flag ? Color.red : Color.blue`, `tint.opacity(0.5)` or `faded(0.5)`, is a color view. It is found by resolving the expression with every change rolled back, tried only for names that are not views and for `Color` method names, so view chains are not resolved twice. A ternary whose first branch is an implicit member and whose second is not, such as `large ? .title : font`, takes its type from the second branch, as Swift infers it from both. Printing, comparing and interpolating these values is rejected, because the engine cannot describe or compare them as SwiftUI does.

### Child views and conditions

A struct conforming to `View` can be used inside a view builder. Each use is a site with its own number, wrapped in a `.viewScope`. The engine creates it and calls its `body` straight away, which gives the same tree SwiftUI would build, though SwiftUI decides when a real `body` runs. Modifiers apply to the result, and a method the view declares itself is not treated as a modifier. Recursion is possible, so the VM limits the tree it hands over.

`if`, `else if` and `else` become a conditional node holding the branch number and that branch's views. An `if` whose conditions are all plain becomes a ternary over the two branch nodes. An `if` with `let` bindings, and a `switch`, become a `.viewStatements` expression: the same `if` or `switch` statement the resolver builds elsewhere, with optional bindings, patterns, `where` clauses and the exhaustiveness check, where each branch assigns its view to a result variable instead of running code. Each case of a switch gets its own path through a balanced tree of conditional nodes, about log2 of the case count deep. The tree's exact shape is not compared with the one `swiftc` builds, but each case has a distinct, stable path, which is what SwiftUI identity depends on. A case keeps the same identity on every render, so state and transitions follow SwiftUI's, and a switch with thousands of cases stays shallow and small. An `else if` chain still nests one level per `else`, which the parser's nesting limit bounds. `@unknown` on a case is rejected. `break`, `var` and other declarations, and other statements in a view builder are rejected.

`if case`, `guard case` and `while case` conditions resolve their pattern with the same code as `switch` cases: enum cases with payload bindings, values, ranges and wildcards. Optional patterns, tuple patterns, `var` bindings (in `switch` cases too) and type annotations are rejected. A pattern's bindings are visible only after the whole pattern, so a value inside it, such as the second `x` in `.two(let x, x)`, reads the outer name, as in Swift. A `guard case` binding is hidden in its `else` body and visible after it, as with `guard let`. A member access or call whose base is not a type name, such as `s?.a` or `t.x.a`, is a value, never an enum case named by its last member, and a `?` that continues a chain is part of that value, not an optional pattern.

An optional chain covers only its spine: the bases, called expressions, subscript bases and force unwraps that lead to its `?`. An argument or subscript index inside it, such as `b?.c` in `a?.f(b?.c)`, is its own expression and starts its own chain, so a nil `b` does not skip the call.

Inside `Chart { }`, a builder resolves as chart content instead of views: marks such as `BarMark` from the table, `ChartContent` modifiers, `ForEach`, `if` and `switch`, with the same nodes as views. Views and child views are rejected there, and marks are rejected outside a `Chart`. Charts APIs need `import Charts`. `.value(label, value)` becomes a plottable node: the label is a string literal, which becomes a localized key as in Swift, or a `String` expression, and the value is an `Int`, `Double` or `String`. Parameters that share a generic, such as `xStart` and `xEnd`, must have the same value type; integer literals in a group with a `Double` become `Double`, as Swift infers.

`ForEach` is handled here rather than through the generated table, because its initializers are generic over the data and the id, which the table cannot express. It becomes a `.forEachViews` expression: the data is an array, a range, or `items.indices`, the id is `\.self` or one stored field of type `Int` or `String`, and the content is a closure with one named parameter, resolved as a view builder. A range with two integer literal bounds may leave out `id:`, as SwiftUI's constant-range form. A computed range without `id:` is rejected, because SwiftUI reads it only once. An array of structs that conform to `Identifiable` may leave out `id:` too, and uses the `id` field, as `id: \.id` would. Such a struct needs a stored `id` of type `Int` or `String` at least as visible as the struct, public for a public struct, as Swift requires. An `Identifiable` enum needs a computed `id` of type `Int` or `String`, such as `var id: String { rawValue }`, which each row calls. For an enum without payloads, `id: \.self` uses the case's index, read by a generated `switch`, because two cases are equal exactly when their indexes are, and `id: \.rawValue` or `id: \.id` call that property. `List(items) { item in ... }`, with or without `id:`, is also handled here and becomes the generated `List(content:)` around one `ForEach` built the same way, because SwiftUI's `List(_:rowContent:)` is generic over the data like `ForEach`, and builds exactly that structure. Its diagnostics name `List`.

### Conformances

A struct may adopt `View`, `Identifiable`, `Equatable` and `Hashable`, and an enum `Identifiable`, `Equatable`, `Hashable`, `CaseIterable` and a `String` or `Int` raw type, which must come first. Other protocols get a diagnostic. `Equatable` and `Hashable` are checked as Swift synthesizes them: every stored field, or every payload, must be of a type that is equatable, or hashable for `Hashable`, so a closure field or a field of a struct that is only `Equatable` inside a `Hashable` struct is rejected. They do not yet make `==` available for structs or enums with payloads. A protocol listed twice is rejected. A raw value enum gets a generated `rawValue` computed property, unless the program declares its own `rawValue` of the raw type, which Swift uses instead, a `switch` over the cases returning each literal, with Swift's defaults: the case name for `String`, and one more than the previous case for `Int`, starting at 0. Repeated raw values, payloads, and raw values without a raw type are rejected. `CaseIterable` gives `allCases`, a generated function returning an array literal of the cases in order, so each use is one call however many cases there are, and is rejected on an enum with payloads. The case index function behind `id: \.self` is generated with it, when the enum is declared, so a rolled-back probe can never drop it. A program-declared `rawValue` must be as visible as the enum, an enum with a raw type needs at least one case, and a `where` clause on a type is rejected. `init?(rawValue:)` is not supported yet.

### Text values

`Text` is a value type too, so a property, parameter, local or function result can hold one. An expression that starts from `Text(...)` outside a SwiftUI call's arguments is resolved as a view and must stay `Text`, so only `Text`'s own methods, such as `bold()` and `foregroundStyle(_:)`, may follow; `Text("a").padding()` is rejected. A `Text` method on a stored value takes it as the receiver. A `Text` value in a view builder is that text node, and a `Text` interpolated into a `Text` literal becomes a text part, API -12, which the bridge appends through `LocalizedStringKey.StringInterpolation`'s own `appendInterpolation(_: Text)`. `var body: Text`, `Text` as a chart label and `+` on `Text` are not supported yet.

### Enumerated pairs

The engine has no tuples, so `enumerated()` returns an array of a generated struct per element type, with fields `offset` and `element`, built by a loop. `$0.offset` and `$0.element` read its fields. Two names that destructure a pair, in a closure (`{ index, item in }`), a `for (index, item) in` loop or a `ForEach` content closure, are aliases: each use reads that field of the pair, so they are constants, as in Swift. `Array(x)` of an array is the array itself. A `for` loop's `where` clause wraps the body in an `if`.

### Localized strings

`LocalizedStringKey` and `LocalizedStringResource` are values a program can store, pass and return. A string literal where one is expected becomes the same interpolation node a `Text` literal produces, so the bridge builds the key or resource the way Swift's string interpolation would. A resource's interpolations are limited to `Int`, `Double` and `String` values, and a `String` variable does not convert to either type, as in Swift. A parameter of either kind accepts a value of that type.

### If and switch expressions

An `if` or `switch` whose every branch is one expression is a value where Swift allows one: after `return`, as a single-expression body's implicit return, as a variable's initial value, on the right of an assignment, or as a branch of another such value. It becomes a statements expression that assigns the chosen branch to a result variable, so only that branch runs. Without a contextual type, the first branch decides the type after its literals take their default types, so `1` and `2.5` in two branches is a mismatch, as in Swift. An `if` without `else`, a branch with statements, and one of these inside a larger expression are rejected. A body whose branches `return` stays a statement.

### Static members and extensions

A `static let` is a global the getter initializes on first read, behind a flag that `main` clears before anything runs, so it starts lazily as Swift's does and its initializer's side effects happen at the same moment. Its initializer is resolved after the field defaults, inside the type, so it can name the type's other static members unqualified. Its type must be `Sendable`, so a type holding a closure is rejected, and a stored `static var` is rejected, as Swift 6 rejects shared mutable state. A static computed property and a `static func` are functions without `self`. They are reached as `Type.name`, `Self.name`, unqualified inside other static members, or as an implicit member where the type is expected, such as `let q: Question = .sample`; an instance member that names one unqualified gets a diagnostic that suggests `Self.name`. An `extension` of a struct or enum the program declares adds methods, computed properties, static members and initializers, and an initializer there keeps the memberwise initializer, as in Swift. Stored properties and enum cases in an extension are rejected, and a conformance in an extension is not supported yet.

### State and interpolation

`@State` and `@Binding` fields hold a reference to a box, and reading one goes through `.stateValue`, so writes work from a non-mutating `body`. `$name` is that reference itself, which is all a binding needs. A `Binding<Bool>`, `Binding<String>`, `Binding<Int>` or `Binding<Double>` parameter, of `Toggle`, `TextField`, `Stepper` or `Slider`, accepts only such a reference whose value type is exactly that type, so `.constant(true)`, `$item.done` and optional strings are rejected. A `ClosedRange` parameter takes a `lower...upper` expression, tried with every change rolled back for `Int` and for `Double`, and becomes a range node, API -10. `Stepper` comes in an `Int` and a `Double` entry, so the binding's state type picks the entry, and a range or step of the other type is rejected, as Swift infers one generic for all three. A `.stateSlot` default asks the VM for the box at this view's position, and evaluates the default only the first time. A view with state can only be created directly in a view builder, not inside another view's arguments, because each view position needs its own site, and `@State` cannot be passed as an argument. A generated `rootSetup` function creates `ContentView` once, after top-level code.

An interpolated literal for a `LocalizedStringKey` parameter becomes a view node of parts, and the bridge rebuilds a real `LocalizedStringKey.StringInterpolation`, so formatting matches Swift. `Int` and `Double` parts keep SwiftUI's format specifiers, `String` parts are appended as strings, and other describable values, such as `Bool`, optionals and arrays, are described first, as SwiftUI's fallback overload does with `String(describing:)`. Literal parts take their default type, so `\(5)` is an `Int`. A `specifier:` argument, handled in `ResolveTextFormats.swift`, must be a string literal with exactly one conversion that matches the value's type, a width and precision of at most two digits, and no `*` or positional argument. It is checked by Unicode scalar, as the C formatter reads it, so a combining character cannot hide a `%`. A mismatched specifier makes SwiftUI read the wrong argument and can crash the host.

### Access

`private` is enforced. A private field, computed property, method or initializer can be used only inside its type, including from closures, local functions and field defaults there. Inaccessible overloads are removed before selection. A memberwise initializer stays usable outside as long as the call passes no private field and every private field has a default. `private(set)` is rejected, because reads and writes would need separate rules.

### Operators

`OperatorFolding.swift` folds SwiftSyntax's flat operator sequences with precedence climbing. We avoid `SwiftOperators` because folding a 555-line file with it took about 3.2 ms, a third of the 10 ms budget.

### Errors

Failures throw `ResolveAbort` and stop only the current statement, so an agent sees every error in one pass. A variable whose declaration failed gets a poisoned type, which silences follow-on errors.

### Initializers

`InitializationFlow` runs on each `init` right after its body is resolved, over the typed tree. It follows every path through an `init`, using a fixed point for loops, and proves that all fields are assigned before `self` is used, that a `let` is assigned once, and that `self.init` runs exactly once.

```mermaid
flowchart LR
    entry["Entry state<br/>unassigned fields"] --> walk["Walk statements"]
    walk --> branch["Branches merge by union"]
    walk --> loop["Loops repeat until stable"]
    walk --> jump["break and continue<br/>carry their state to the target"]
    branch --> exit["Every return and the end<br/>must have nothing unassigned"]
    loop --> exit
    jump --> exit
```

## Limits

Expression depth 128, view expression depth 128, type depth 32, and 1024 elements in an operator sequence.

## Files

- `Resolver.swift`: entry point, scopes, capture tracking, deferred checks.
- `TypeSolver.swift`: type variables and unification.
- `ResolveDeclarations.swift`: types, signatures, initializers, function bodies.
- `ResolveStatements.swift`: statements, assignment and mutability, exit analysis.
- `ResolveExpressions.swift`: literals, members, operators, optional chains.
- `ResolveCalls.swift`: calls, overloads, builtins, closures.
- `ResolvePatterns.swift`: `switch` patterns.
- `ResolveViews.swift`: `View` conformances, view builders, API matching and the root view.
- `ResolveStatics.swift`: static properties and methods, and the lookups that reach them.
- `ResolveConformances.swift`: the protocols a type may adopt, raw values, `allCases`, and the checks Swift makes on `Equatable`, `Hashable`, `CaseIterable` and `Identifiable`.
- `ResolveCollections.swift`: higher-order array methods lowered to loops.
- `ResolveSorting.swift`: the standard library's sort, built as statements.
- `ResolveTextFormats.swift`: `specifier:` parts in a text interpolation, and the check that keeps the specifier safe.
- `ViewAPI.swift`: the shape of the API table.
- `Generated/SwiftUIAPI.swift`: the API table, generated by `bindgen`.
- `ResolveTypes.swift`: type syntax to `TypeRef`.
- `OperatorFolding.swift`: operator precedence.
- `InitializationFlow.swift`: definite initialization.
