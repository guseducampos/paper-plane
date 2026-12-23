# EngineCompile

The stage that lowers the typed tree to bytecode. It decides where every value lives and has no SwiftSyntax dependency. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

`compile(_:map:)` turns a `ResolvedProgram` into a `Compilation`: a `Program` from `EngineBytecode`, or diagnostics.

## How it works

```mermaid
flowchart TD
    resolved["ResolvedProgram"] --> module["ModuleCompiler<br/>indexes functions, pools constants"]
    module --> emitter["FunctionEmitter<br/>one per function"]
    layout["LayoutTable<br/>slots per type"] --> emitter
    emitter --> statements["EmitStatements"]
    emitter --> expressions["EmitExpressions"]
    emitter --> places["EmitPlaces"]
    places --> observers["EmitObservers<br/>writes that run willSet and didSet"]
    observers --> code
    statements --> code["FunctionCode"]
    expressions --> code
    places --> code
    code --> program["Program"]
```

### Layout

Every type flattens to a count of raw and reference slots:

| Type | Raw | Reference |
|---|---|---|
| `Int`, `Double`, `Bool` | 1 | 0 |
| `UUID`, `Range<Int>`, `ClosedRange<Int>` | 2 | 0 |
| `String`, `Substring`, `Character`, arrays, slices, reversed collections, closures, views, `Color`, `Font`, `Angle` | 0 | 1 |
| `T?` | 1 + T | T |
| Struct | sum of fields | sum of fields |
| Class | 0 | 1 |
| Enum | 1 + largest payload | largest payload |

### Registers and calls

Registers are allocated like a stack: a scope or statement takes slots and gives them back, clearing reference slots as it does. An invariant follows from that: reference slots above the current top are nil.

A call places its arguments at the top of the caller's frame, and that window becomes the start of the callee's frame, so arguments are never copied again. Results come back at the start of the window, or just after `self` for a mutating call.

```mermaid
flowchart LR
    self["self<br/>methods only"] --> parameters["parameters"]
    parameters --> captures["captures"]
    captures --> selfClosure["own closure<br/>recursive local functions"]
    selfClosure --> locals["locals and temporaries"]
```

Before a call, each argument's type must share its parameter's registers: the same raw and reference slot counts, and for a closure the same counts for each of its parameters and its result. A mismatch is a resolver bug, such as passing a `(Int) -> Row` closure where `(String) -> Row` is expected, and would make the callee read a slot nobody wrote, so the compiler refuses the program with `typeMismatch` instead of letting it reach the VM.

A mutating call moves `self` into the window and moves it back afterwards, which is Swift's copy-in copy-out. Moving instead of copying keeps an array's reference count at one, so appending inside a mutating method does not copy the array.

### Places

Assignment targets are described by a `Place`, because a write has two phases. Indexes are evaluated first, then the right-hand side, then the access happens. `withAccess` handles writing through locals, fields, array elements, unwrapped optionals, boxes and globals. `withRead` is the read-only version.

Every write to a stored property goes through `preparePlace` and `withAccess`, whether it is an assignment, a compound assignment, a mutating call, an `inout` argument, a builtin or library call that changes its first argument, or an optional chain that changes a value. `preparePlace` asks `firingObservers` whether the field has observers that this write runs, and wraps the place as `.observed`; every other place is unchanged, so a property without observers costs what it did before. The observers do not run for a write to `self` in the type's own initializer, or for a write to the property from its own observer, except in an `@Observable` class, whose observers also run for their own writes and whose initializer rejects a change the resolver did not record as initializing. `withObservedAccess` holds the owner, the struct in its place or the object's reference, for the whole write. With only a `didSet` that ignores `oldValue`, it changes the property in place and then calls `didSet`, as Swift's simple `didSet` does; when the change is a checked throwing mutating call or `inout` call through a place that runs observers, `emitMutatingCall` moves the thrown flag and error into frame registers right after the call and clears them, so a `try` inside an observer neither sees nor clears the caller's error, restores them once the access ends, and hands the saved flag down as `abandonedChangeFlag`; `didSet` is skipped when the call threw, as Swift abandons the `modify` access, except in an `@Observable` class, whose tracked setter still runs it. Otherwise it copies the property, applies the change to the copy, copies the old value if `didSet` reads it, calls `willSet` with a copy of the new value, stores it and calls `didSet`, as Swift's get and set do. A struct's observers are called like a mutating method on the owner's slots, a class's with a copy of the reference. A nested write runs the inner property's observers before the outer one's, because the inner write happens inside the outer access. The right-hand side and every index are evaluated before `willSet`, as before.

A place rooted in a `@State` box, a field of a `@State` value, or a field of an `@Observable` class is also wrapped as `.tracked` with its storage register, and a binding place notes its binding, so the VM can record the write's animation transaction and save the storage's contents while they are still whole. A write that does not span user code turns its first box load into `boxLoadRawNotingWrite` or `boxTakeRefNotingWrite`; one that does gets a `noteWrite` instruction, after the user code for a `@State` value and a binding, which `withAccess` copies rather than takes then, and before it for an `@Observable` field, where Swift notifies, and a `@State` field with observers notes its owner after them. Locals, globals and fields of other classes are not wrapped, so their writes cost what they did before.

A mutating access to a box or global that can run user code sets an access flag, so a conflicting read traps as compiled Swift does. `@State` and `@Binding` places are the exception: Swift reaches them through a getter and a nonmutating setter, so a mutation that runs user code, such as `bump(&counts[0])` or `tally.apply { ... }`, copies the value out, runs, and stores it back, and a read of the same state inside sees the old value instead of trapping. A pattern compiled against a value of another type, which the resolver never produces, traps with `patternOfAnotherType` instead of matching. An object's storage is flagged per stored property, as Swift checks each property of a class on its own: the access marks the slots of that property in a 64-bit mask, 32 raw and 32 reference slots, and a load or store traps only on a marked slot, so `selection?.name = draftName` in a method runs. An object with more than 32 raw or 32 reference slots is flagged as a whole, as every other box is. An optional chain that modifies a variable while its own body reads an overlapping part of it, such as `values?[0] = values!.count`, is rejected with `overlappingAccess`, as `swiftc` rejects it statically. Paths through different stored fields of a local struct do not overlap, so `s.values?[0] = s.n` runs. A captured local is boxed, and its flag covers the whole variable, so a disjoint read in the chain's body, or a closure in it that captures the variable, would trap where `swiftc` runs; it is treated as a whole and rejected instead. A read through a local function call still traps at run time, as in `swiftc`. A subscript or force unwrap ends the path, because it accesses the whole value, so `xs[0].values?[0] = xs[1].n` is rejected. A top-level variable that only top-level code uses lives in registers with no flag, so it is treated as a whole, and the program is rejected where `swiftc` would trap at run time. One that a function or closure also uses is a global with a flag, and traps as in `swiftc`. Conflicts through a call or closure are left to the runtime flag.

### Objects

A class value is one reference slot. Its stored properties live in a storage object made by the `makeObject` library call from the storage struct's slots. A field of an object, written by the resolver as `.field(.stateValue(object), index)` or reached directly through a class-typed base, is a `boxField` place: reading it loads only that field's slots, and writing it takes and stores only them, so a large object is not copied for each access. An access that spans user code flags the whole object, as a `@State` box is flagged. A class initializer builds its storage in registers and returns a new object.

### Library calls

A `trapIfContainersNestTooDeeply` builtin, which the resolver emits before a presentation builds its content, jumps over a `trap` with `containersNestedTooDeeply` when its argument is false, so a chain of presentations stops at the same limit as nested containers. `trapIfNavigationWouldReorder` and `trapIfNavigationTooDeep` work the same way with `navigationWouldReorder` and `navigationTooDeep`, for the navigation pushes the engine cannot order as SwiftUI does and for a stack past `maximumPushedScreens`. A `.library` builtin evaluates its arguments in order into one window of consecutive raw and reference registers and emits one `library` instruction with an `extended` word. A call that changes an array in place, such as `swapAt` or `append(contentsOf:)`, prepares the array as a place first, as `append` does, and passes its slot under the place's access. `Array(repeating:count:)` adds the element's raw and reference strides as constants, so the VM can copy any element type. `+` on arrays is a concatenation, and `+=` appends in place. `Substring` and `Character` compare and describe as strings.

### Fewer dispatches

The emitter picks the instructions that do several steps at once, without changing what a program does, where it traps or how many steps it takes (`StepAccountingTests` holds the steps, step-limit stops and overflow positions recorded before round 49):

- A compound assignment of an integer literal that fits in 16 bits after negation for `-=` (computed with an overflow-reporting subtraction, so `x -= -9223372036854775808` keeps the general form), such as `x += 1` or `x -= 1000`, becomes one `addIntImmediate` on the place, inside the same access and at the same position as the `addInt` it replaces.
- An `if`, `guard` or `while` condition jumps on the register its value already lives in, and `!x` jumps with `jumpIfTrue` on `x`.
- A condition, or a ternary's, that orders two `Int`s with `<` or `>` becomes one `jumpIfGreaterEqualInt`, operands swapped for `>`. Its offset has 16 bits and is only known when the jump is patched, so a function in which one would not fit is emitted a second time with the fusion off, its diagnostics, expression count and capture layouts rolled back first.
- A loop over an array, and a `while` whose condition orders two plain local `Int`s, test once on entry with `jumpIfGreaterEqualInt` and end with `chargedJumpIfLessInt` back to the first instruction of the body. A body too long for the 16-bit offset ends with the old jump back to the entry test. A `while` over anything else keeps the test at the top, because testing it at the bottom would evaluate it once more before the step limit stops.

### View rows

Range patterns compare with the string instructions for `String`, `Substring` and `Character` subjects, and with the number instructions for `Int` and `Double`. Arithmetic, compound assignment, range patterns and view arguments concatenate for every textual type and refuse any type they have no instruction for with an internal `typeMismatch` diagnostic (`reportUnexpectedType`), which only a resolver bug can produce, instead of emitting an integer or view instruction on registers that hold something else.

A keyed view scope evaluates its key into a temporary, enters it with `viewEnterKey`, emits its body and exits, the same instructions a `ForEach` row uses.

A `ForEach` row holds its key, a string for a `String`, `Substring` or `Character` id and a number otherwise, its children as one views array, and the `idKind` of its `.forEachViews`, loaded as an integer constant, which the bridge uses to keep ids of different Swift types apart. When the row's body is a single array, such as the statements expression a builder with a `let` becomes, that array is the row's children itself; wrapping it in another array once made the VM read an array as a view and crash the host.

### Evaluation order

Order follows Swift, and the conformance suite checks it:

- Explicit arguments run first, then default arguments, then `let` field defaults.
- Array bases load after their indexes.
- Closure callees and non-mutating method bases load before their arguments.
- A value read in place is copied first if a later operand could mutate it.

### Errors

Errors need no new instructions. Each function keeps a stack of error exits while it is emitted: a `doCatch` or an `optionalTry` pushes a jump target, a `forcedTry` pushes a trap with `errorNotHandled`, and below them a throwing function returns at once, leaving its result slots as they are for the caller to discard, `main` traps with `errorAtTopLevel`, and any other function traps with `errorNotHandled`, which the resolver makes unreachable. A `checkedCall` emits its call, then reads the hidden flag and jumps to the innermost exit when it is set; a `throwError` stores the error and jumps the same way. A jump to a `doCatch` or `optionalTry` clears the reference registers above its scope, as `break` does, so a throw from the middle of an expression or a loop releases every temporary. A throwing call inside an optional chain that changes a value would leave the value taken out of its box, so the compiler rejects it, and an `await` there for the same reason. A `taskSleep` builtin becomes one `suspend` instruction.

## Representation guard

The compiler refuses, with `typeMismatch`, a program where a value would land in registers laid out for another type, which only a resolver bug can produce: an argument of a direct, mutating, local or closure call whose layout differs from its parameter's, including `self` of a mutating call, an argument count that differs from the parameter count, and a closure or function reference whose own parameters and result differ in layout from the type it is used as, which covers closures the VM calls itself, such as `map`, `ForEach` content and `onChange` actions. `RepresentationGuardTests` builds each case by hand.

## Limits

A function may use at most 65,535 registers in each bank. A single value may use at most 16,384 slots. Emission stops after about one million expressions, because field defaults expand inline and can grow exponentially.

## Files

- `Compiler.swift`: `compile`, `ModuleCompiler`, constant pools, budgets.
- `Layout.swift`: `Layout`, `Slots`, `LayoutTable`.
- `StateShapes.swift`: gives each declared `@State` property a slot number of its own, from 64 up, and records its name, view and `StateShape`, so the VM can read the value back as JSON. Up to 4,096 properties are described.
- `FunctionEmitter.swift`: frames, register allocation, jumps.
- `EmitLazyRows.swift`: a lazy `ForEach`: its site's view scope, the bounds or the data and its keys, the row closure, the leased rows built in a loop of closure calls, and the lazy rows node with its list row flag and the index of its capture comparison; `RowCaptureShapes.swift` builds that comparison, the offsets and shapes of the row closure's captures that `swiftc` would capture, each compared as SwiftUI compares a captured value (plain data bit for bit, `Equatable` values that hold references by their synthesized `==`, a type with its own `==` or a SwiftUI value left out), and one per closure function when a compared value is a closure; each shape is built once per type, comparison mode and depth (at most 12) and shared, so types nested through arrays cost one shape per type, and an array whose elements hold a box or a closure gets `arrayOfLiveValues`, read element by element when the tree is read, while a set or dictionary of them is left out; every part list, of a closure's captures, a structure's fields or an enum case's payload, puts the parts that hold no box or closure first (`PartsInCollectionOrder`), so the VM collects them before a live part can spend its budget; and the row closure's body, which reads its element by index and emits the same row node as the eager path, with the row's index and lease generation added.
- `EmitStatements.swift`: control flow, loops, `switch`, patterns.
- `EmitExpressions.swift`: expressions and calls.
- `EmitPlaces.swift`: places, assignment, mutating calls, builtins.
- `EmitObservers.swift`: writes to properties with `willSet` or `didSet`.
- `EmitErrors.swift`: the error handlers of `checkedCall`, `throwError`, `doCatch`, `optionalTry` and `forcedTry`.

### Equality

`==` and `!=` compare by type. Numbers, strings and enums without payloads use one instruction. A `UUID` compares both halves. An optional compares its tags, then its values. An array compares its counts, then each pair of elements in a loop, stopping at the first mismatch. A struct, or an enum with payloads, calls the `equality` function its declaration carries, with copies of both values in the call window, so a recursive type compares through calls rather than code that expands forever. A call to a function marked `throws` that is not the direct operand of a checked call, which the resolver never builds, is refused with `typeMismatch`, so a throwing callee can never return into a frame that would read a result it did not write. `<`, `>`, `<=` and `>=` on a struct, or on an enum with payloads or its own `static func <`, call the matching function of the declaration's `ordering` the same way, and a struct or such an enum without one is refused with `unsupportedType` rather than compared as anything else; an enum without payloads and without its own `<` compares its case indexes, which is the order Swift synthesizes. `contains(_:)` loops with the same comparison for any element type that is not a number, a string or a payload-free enum.

A view node is built by `makeView` from its arguments laid out in registers. A closed range argument, API -10, is checked first: the compiler compares its two bounds with `leInt`, or `leDouble` for `Double` and `Date` bounds, and traps with `invalidRange` when the lower bound is above the upper one, or either is NaN, as Swift's `ClosedRange` initializer does. A binding passed to a control becomes a `.boolBinding`, `.stringBinding`, `.intBinding` or `.doubleBinding` argument by its value type. A `.projection` loads its path into consecutive raw registers, field offsets from `LayoutTable` as constants and indexes as evaluated expressions, in source order, and emits a `binding` instruction that builds the projection from its base. A `.bindingValue` place reads through a `binding` read, and a write or mutating call takes the leaf's value into temporaries, marks the root as being modified when user code runs in between, and stores it back, as a box place does.
