# EngineBytecode

The contract between the compiler and the VM. It defines what a compiled program looks like and depends on nothing. The resolver also reads `RoundingRuleCode` from it, so the codes it writes into a program are the ones the VM reads. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `Opcode` and `Instruction`: the instruction set.
- `FunctionCode`: one compiled function.
- `Program`: everything needed to run, with no reference to source or syntax, including `rootSetup`, `rootView`, `actionInvoker` and `taskInvoker`, the functions a host calls to set up the root view once, build it, run an action, and run a task's closure.
- `suspend`: the instruction that ends a run with `suspended`, naming the register that holds a sleep in nanoseconds and the one that takes whether the task was cancelled. `maximumLiveTasks` is the limit on tasks alive at once.
- `ViewLayout`: the API number, argument kinds and source position of a `makeView` instruction, so layouts are shared only by views written at the same place. A `date` argument is a raw `Double` of seconds since the reference date, and a `dateBinding` a binding to one; the VM hands both to the bridge as doubles after checking them against ±1e12 seconds, instead of the ±1e9 every other view number gets, so dates after 2032 can be shown.
- `CaptureLayout`: which registers a closure copies when it is created.
- `PackageResourceSet`, `ModuleResources`, `AssetColor` and `AssetImage` (`PackageResources.swift`): the resources of a program's package modules, as plain data that the engine and the bridge share: each module's strings bundle folder, its color sets as components in sRGB or Display P3 with an optional dark variant, and its image sets as files per scale, picked for a display scale as the asset catalog picks them (the smallest scale at least the display's, else the largest).
- `RowCaptureComparison`, `CapturedPart` and `CapturedShape` (`RowCaptureShapes.swift`): where a lazy row closure's compared captures sit in its storage and how each is compared, kept in `Program.lazyRowCaptureComparisons` (one per lazy site, its index in the lazy rows node) and `closureCaptureComparisons` (per closure function, for captured closures).
- `ValueDescriptor`: how to print a value, used by `print` and string interpolation. A struct prints its name and fields, an enum its case name and payload, and `anyOf` the value inside `any Error`, each with the strides and offsets of its parts.
- `TrapReason`: every way a running program can stop abnormally.
- `BindingOperation`: what a `binding` instruction does, named by its `extended` word: make a projection or a constant, read, take or store a value, or mark a root as being modified.
- `LibraryOperation`: what a `library` instruction does, named by its `extended` word, with the small code tables its arguments use: `CharacterProperty` and `CharacterNumber`, named after the `Character` members they run, `TrimmedCharacters`, `NumberFormatKind`, `NumberPrecisionKind` (single, closed and half-open fraction lengths and significant digits), `NumberGroupingCode`, `NumberSignCode`, `NumberNotationCode` and `RoundingRuleCode`, and `maximumFormatPrecision`, the largest single precision passed to Foundation. Its cases match `LibraryFunction` in `EngineIR` one for one, by name and raw value; a test checks the pair and the compiler looks each operation up by raw value.
- `UUIDOperation`: what a `uuid` instruction does, named by its `extended` word: make a random version 4 `UUID`, format one as its uppercase string, or parse a string into an optional one.

## How it works

```mermaid
flowchart TD
    program["Program"] --> functions["functions: FunctionCode"]
    program --> constants["rawConstants and strings"]
    program --> descriptors["descriptors: ValueDescriptor"]
    program --> captures["captureLayouts: CaptureLayout"]
    program --> globals["global slot and variable counts"]
    functions --> code["code: Instruction"]
    functions --> positions["positions: one UTF-8 offset per instruction"]
    functions --> frame["frame size and capture slots"]
```

An `Instruction` is 8 bytes: a 16-bit opcode and three 16-bit operands, `a`, `b` and `c`. Jumps and constant indices use `wide`, a 32-bit value stored across `b` and `c`. Instructions needing a fourth operand are followed by an `extended` word.

Opcodes are typed: `addInt` and `addDouble` are different instructions. The compiler already knows every type, so the VM never inspects a value to decide what to do.

A few instructions do the work of several, so a common sequence costs one dispatch. `addIntImmediate` adds a 16-bit constant held in `c`, with the same overflow trap as `addInt`. `jumpIfGreaterEqualInt` jumps forward by the 16-bit offset in `c` when `a >= b`, the failure branch of an `Int` `<` or `>` condition. `jumpIfLessInt` closes a counted range loop: it jumps back while `a < b` and charges a step only when it jumps. `chargedJumpIfLessInt` closes a loop over an array or a `while` over two local `Int`s: it always charges the step the jump back it replaces charged, jumps back while `a < b`, and when the step budget runs out it pauses or stops at the instruction just before the loop's first instruction, which is the loop's one-instruction entry test, so the step limit stops such a loop at the line and the point the unfused loop stopped at, and resuming tests again.

Operands index one of two register banks, chosen by the opcode:

| Bank | Holds |
|---|---|
| Raw | `Int`, `Double` bits, `Bool`, a `Date`'s seconds since the reference date, optional and enum tags, the two 64-bit halves of a `UUID` |
| Reference | Strings, arrays, closures, boxes for captured variables, views |

`Instruction` is `@frozen` with `@inlinable` accessors, so the VM's dispatch loop has no call overhead across modules.

## Files

- `Instruction.swift`: `Opcode`, `Instruction`, `TrapReason`, `BindingOperation`, `UUIDOperation`.
- `Program.swift`: `FunctionCode`, `CaptureLayout`, `ValueDescriptor`, `Program`, including `shapeInvoker`, `canvasInvoker` and `lazyRowInvoker`, the drawing, gesture, canvas and Metal shader node numbers and limits (`spatialTapGestureViewAPI`, `dragGestureViewAPI`, `canvasViewAPI`, `maximumCanvasNodes`, `metalShaderViewAPI`, `maximumMetalShaderSourceBytes`, `maximumMetalShaderParameters`, `maximumMetalShaderLoopIterations`, `maximumMetalShaderLoopNesting`, `maximumMetalShaderLoopProduct`, `maximumMetalShaderTotalLoopIterations`, `maximumMetalShaderNodes`, `maximumAxisStrideCount`), the lazy rows node number and its limits (`maximumLazyRows`, `maximumLazyListRows`, `maximumLazyRowSteps`, `maximumLazyRowStepsPerTurn`, `maximumLazyRowSizingSteps`), the `Program` fields `lazyRowRestoredRawSlots` and `lazyRowRestoredRefSlots`, the slots of the navigation globals the VM restores after every on-demand row build, and `PathSegmentLayout`, the operand count of each path command, which the VM and the bridge share.
- `MetalShaderValidation.swift`: `MetalShaderValidator` and `MetalShaderValidationError`, shared by `EngineResolve` (static compile-time validation of literal shaders) and `EngineSwiftUI` (runtime validation of dynamic shaders) using an ASCII lexer to enforce size caps, forbid backslashes, digraphs, brackets, preprocessors, pointers, memory/resource/subgroup keywords, unbalanced braces, and loop-variable mutations, and verify strictly bounded decimal `for` loop bounds, nesting (≤ 2), nested product (≤ 256), and cumulative loop iterations (≤ 512).
- `StateShapes.swift`: `DescribedState` and `StateShape`, the layout of a `@State` value for a snapshot.
- `LibraryOperation.swift`: `LibraryOperation` and the code tables of its arguments.
