# EngineIR

The typed tree that `EngineResolve` produces and `EngineCompile` consumes. It has no SwiftSyntax dependency, which is what lets the syntax tree be dropped before compiling. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `TypeRef`: a type, including `.variable` while inference is in progress, `.view` for the result of a view's `body`, `.swiftUIValue` for a `Color`, `Font` or `Angle` value, which is a view node at run time, `.uuid` for Foundation's `UUID`, which is two raw slots, `.date` for Foundation's `Date`, one raw slot holding its seconds since the reference date, `.substring` and `.character`, which are strings at run time, `.sequence` for an `ArraySlice`, a `ReversedCollection`, an `IndexSet`, a `Set`, a `Dictionary`, whose element is a generated `(key:value:)` pair struct, or a dictionary's `keys` or `values`, each an array at run time, and `.range` for an `Int` range, which is two raw slots.
- `StructDecl`, `EnumDecl`, `StructField`, `EnumCaseDecl`: user types. A class is a `StructDecl` whose `classStorage` holds its fields' storage struct, with `isObservable`, `isMainActor` and an `environmentKey`; a field marked `isBindable` is a view's `@Bindable` property. A struct or an enum with payloads that is compared with `==` carries its `equality` function, the program's own `static func ==` or one the resolver synthesizes, which the compiler calls wherever it compares two such values. A `Comparable` one carries its `ordering`: the program's `static func <` and three functions the resolver builds from it, as Swift's defaults do, `>` as `rhs < lhs`, `<=` as `!(rhs < lhs)` and `>=` as `!(lhs < rhs)`.
- `FunctionDecl`, `Variable`, `Parameter`: functions, closures and their storage. A `willSet` or `didSet` function has `observedField`, and an initializer of an `@Observable` class lists in `initializingWrites` the assignments that store without running observers.
- `PropertyObservers`: a field's `willSet` and `didSet` functions, whether `didSet` reads `oldValue`, and `firesForOwnWrites` for an `@Observable` class.
- `Expr`, `Stmt`, `Pattern`, `Condition`: code with every decision already made. A `.view` expression holds its API number and one optional value per parameter.
- `ResolvedProgram`: the finished result, with the action, task and shape invokers.

## How it works

```mermaid
flowchart TD
    program["ResolvedProgram"] --> main["main: FunctionDecl"]
    program --> functions["functions: FunctionDecl"]
    program --> bindings["typeBindings"]
    main --> body["body: Stmt"]
    body --> expr["Expr: kind, type, position"]
    expr --> type["TypeRef"]
    type --> bindings
    body --> variable["Variable: captured, boxed or global"]
```

The tree records conclusions, not source. A call names the exact `FunctionDecl` it reaches, so overloads are gone, and an omitted argument appears as an explicit `.defaultArgument`.

Types may still contain variables after resolving. `ResolvedProgram.resolved(_:)` follows `typeBindings` to the final type, so the compiler never sees an unresolved one.

`Variable` flags say where a value lives. They are set while resolving, once every use has been seen:

| Flag | Meaning |
|---|---|
| `isFileScope` | Declared at the top level of the program |
| `isGlobal` | Top-level and used from a function or closure, so it lives in global storage |
| `isCaptured` | Used from a nested closure or function |
| `isBoxed` | A captured `var`, so it lives in a shared heap box |

`Traversal.swift` holds the walks that several stages share: `children`, `rootVariable`, `mutates(where:)`, `literalValue`, and `Stmt.expressions`, `Condition.expressions` and `Pattern.expressions`, which `children` uses to reach into statements, and `Condition.boundVariables` and `Pattern.boundVariables`, the variables a condition binds. `mutates(where:)` finds a write to a place in a mutating call, an array builtin, an optional chain and the statements of a statements expression, where `Stmt.assigns` counts assignments, compound assignments and delegated initialization, also nested in branches, loops, switches, blocks, `do`-`catch` and optional chains. `children` stops at a default argument, because its value is shared by every call that uses it and walking into it repeats work exponentially through nested defaults, and the resolver rejects any variable in a local function's default value and any local in another function's default, so a default never reads or writes the caller's registers.

`.stateValue` reads a `@State` box. `.bindingValue` reads or writes through a binding, which may be a box, a `.projection` (a base binding plus `ProjectionStep`s of stored fields and array indexes) or a `.constantBinding`.

`.keyedViewScope(key:_:)` enters a view position keyed by an `Int` under the current one, as a `ForEach` row does, so state inside it follows the key; navigation keys each pushed value screen by its entry's serial with it.

Errors have their own nodes: `checkedCall` wraps a call to a throwing function with the read of the hidden flag that says it threw, `optionalTry` and `forcedTry` are `try?` and `try!`, `throwError` stores an error and leaves through the innermost handler, and `doCatch` holds a `do` body and the dispatch that runs when it throws. `FunctionDecl.isThrowing` and `isAsync` record a function's effects, and `EnumDecl.isExistentialError` marks the synthesized `any Error` enum.

One expression holds statements: `.viewStatements(body, result:)` runs statements that assign `result`, and its value is `result`. View builders use it for an `if` or `switch`, whose branches assign their view, and the resolver uses it for higher-order array methods lowered to loops and for view builders that declare `let`s, despite the name.

## Files

- `Types.swift`: `TypeRef`, user type declarations and `DeclaredState`, the name and view a `@State` slot was written with.
- `Tree.swift`: functions, variables, expressions, statements, `ResolvedProgram`, and `LazyRows`, a lazy `ForEach` with its synthesized row closure.
- `Traversal.swift`: shared tree queries.
- `LibraryFunction.swift`: the library calls a `.library` builtin names, and which of them change their first argument in place.
