# EngineIR

The typed tree that `EngineResolve` produces and `EngineCompile` consumes. It has no SwiftSyntax dependency, which is what lets the syntax tree be dropped before compiling. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `TypeRef`: a type, including `.variable` while inference is in progress, and `.view` for the result of a view's `body`.
- `StructDecl`, `EnumDecl`, `StructField`, `EnumCaseDecl`: user types.
- `FunctionDecl`, `Variable`, `Parameter`: functions, closures and their storage.
- `Expr`, `Stmt`, `Pattern`, `Condition`: code with every decision already made. A `.view` expression holds its API number and one optional value per parameter.
- `ResolvedProgram`: the finished result.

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
| `isFileScope` | Declared at the top level of the program, or `@State` |
| `isViewState` | `@State` in `ContentView`, stored as a hidden global |
| `isGlobal` | Top-level and used from a function or closure, so it lives in global storage |
| `isCaptured` | Used from a nested closure or function |
| `isBoxed` | A captured `var`, so it lives in a shared heap box |

`Traversal.swift` holds the walks that several stages share: `children`, `rootVariable`, `mutates(where:)` and `literalValue`.

## Files

- `Types.swift`: `TypeRef` and user type declarations.
- `Tree.swift`: functions, variables, expressions, statements, `ResolvedProgram`.
- `Traversal.swift`: shared tree queries.
