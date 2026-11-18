# EngineVM

The stage that runs programs. It executes bytecode, owns the program's memory, and enforces resource limits. It knows nothing about source or syntax. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `Machine`: created from a `Program`. `run(stepQuantum:)` executes until the program stops or pauses.
- `MachineStatus`: `completed`, `paused`, `suspended` or `trapped`.
- `ResourceLimits`: steps, call depth and memory.
- `HeapStatistics`: live objects and bytes, used by leak tests.
- `ViewNode`: a view tree copied out of the VM for the bridge.
- `ProgramFailure`: a stopped program's reason, line, column and message, shared with the bridge so a host can show it.
- `ProgramEvent`: an action press or a binding write, the unit a host hands to `ProgramSession.handle`.
- `Machine.writeBinding` and `BindingWrite`: store a value from a control into the place a binding names, and report whether it was written, ignored, over the memory limit, or trapped.

## How it works

```mermaid
stateDiagram-v2
    [*] --> Running: run
    Running --> Paused: step quantum used
    Paused --> Running: run
    Running --> Completed: entry function returns
    Running --> Trapped: trap or limit
    Completed --> [*]
    Trapped --> [*]
```

`run` is one loop over a `switch` on the opcode, using raw pointers for the program counter and both register banks. Frames live on the heap, not the Swift stack, so a recursive program cannot overflow the host, and pausing is just returning from `run`. The saved state is enough to continue from the same instruction, which is what `await` will build on.

Steps are counted on calls and backward jumps, not on every instruction, so the check costs almost nothing in straight-line code. It also means a pause only happens at those points. A call pauses only once the budget is overspent, so even a quantum of 1 gets through calls, and a quantum below 1 counts as 1. Every step that ran is charged, so the step limit stops a program at the same point at any quantum. The dispatch loop's speed is fragile. Two small edits each made the VM benchmark about 20% slower: clamping the quantum inside `run`, and removing the unused `stepQuantum` parameter from `pauseOrTrap`. The cause is not known, so `startingBudget` stays non-inlined and that parameter stays.

### Memory

```mermaid
flowchart LR
    machine["Machine"] --> raw["Raw stack<br/>numbers"]
    machine --> refs["Reference stack<br/>object pointers"]
    machine --> frames["Call frames"]
    machine --> globals["Globals"]
    refs --> string["String object"]
    refs --> array["Array object<br/>raw and reference buffers"]
    refs --> storage["Storage object<br/>closure or box"]
    array --> string
    storage --> array
```

`Heap` allocates objects by hand and counts references itself. The counts are non-atomic, which is safe because a `Machine` runs on one thread and much cheaper than ARC. There are no Swift classes or existentials in hot paths.

- **Copy on write:** arrays copy when mutated with a reference count above one, as Swift's do. `arrayInsert` and `arrayRemoveAt` shift the elements after the index in place and trap with `indexOutOfRange` outside `0...count` and `0..<count`. They run in non-inlined functions, to keep the dispatch loop small.
- **Destruction:** releasing uses a worklist, so a long chain of closures cannot overflow the stack.
- **Teardown:** `releaseAllValues` frees everything, and leak tests assert that nothing remains.
- **Reference cycles:** these leak while the program runs, as they do in compiled Swift, and count toward the memory limit. Objects of classes are storage made with `makeObject`, whose `function` field is -4, and the heap keeps a set of them, so `releaseAllValues` frees objects that only a cycle keeps alive: it holds every remaining object, empties their reference slots, then frees them.

### Views

`makeView` builds a view as a storage object whose `function` field holds the index of its `ViewLayout`, which names the API and each argument's kind. Views use the same reference counts and limits as everything else. A numeric argument beyond ±1e9 traps, except inside text interpolation, as do infinity and NaN; of a tab node, API -27, only the badge count is checked, because its other numbers are flags and a selection value SwiftUI only compares, because SwiftUI can crash on extreme values and a program can compute one at runtime. The sweep test covers each number parameter up to 1e9. A literal `.infinity` for `frame`'s `maxWidth` or `maxHeight` reaches the VM as a marker view with API `unboundedNumberViewAPI`, which is not a number and is not checked, and `ViewNode.double` reads it as `.infinity`. A computed infinity still traps. The marker is a view node, so it counts toward the node and depth limits like any other. A computed value such as `.title.bold()` is also a view node, built by a value entry with `api >= 0`, so its numbers are checked and each link of a chain counts toward the depth limit. The resolver counts the same links inside one expression, including a chain of methods on a stored value such as `tint.opacity(0.5).opacity(0.5)`, so a chain written out where it is drawn that the VM would refuse is rejected at check time. A chain built up at run time, such as `tint = tint.opacity(0.9)` in a loop, or a long chain stored in a `let` and drawn deep in the tree, can still pass the check and then stop the tree with `viewTreeTooLarge` past the depth limit. A static value stored in a variable, such as `let tint: Color = .blue`, is a view node with API `staticValueViewAPI`, -11, holding the index of the static member, and `ViewNode.staticValue` reads it. Its index is not a number the program computed, so it is not checked. `beginCall` runs another function after the program finishes, sharing the same step limit, and `takeViewResult` copies the returned view into a `ViewNode` and releases it.

### Objects

`Objects.swift` runs the class operations: `makeObject` copies a storage struct's slots into a new object, `objectsIdentical` compares two optional references, and `environmentPush`, `environmentPop` and `environmentRead` keep the stack of objects that `.environment(_:)` put in scope while a tree is built, keyed by class. A read that finds nothing traps with `missingEnvironmentObject`, whose message names the class through `MachineTrap.detail`, or reads `nil` for an optional field. The stack is released with everything else.

### Globals

A global that can legitimately hold a nil reference, such as an optional or an enum, gets an initialized flag, because a nil reference cannot show whether it has been set. Other reference globals use nil to mean unset, and both ways of reading too early trap.

### View state

`viewEnter` and `viewExit` track a view's position as a parent position plus a call site, and `viewEnterKey` as a parent position plus a `ForEach` element's id, so the state of views inside a row follows its element. A render that enters more positions than the 20,000-node limit traps at once, because every position becomes at least one node, which keeps the uncharged position tables bounded. `@State` boxes are kept in a table keyed by position, so a view keeps its state when its parent renders again. After each render, positions that were not visited are released, which is what happens to state when a view leaves the tree.

### View tree limits

Child views can recurse, so a program can build a tree far larger than its source. Containers that are costly to lay out when nested, the navigation container (API -19), the tab view (API -26), the picker (API -30), the split view (API -35) and `Form`, whose generated API numbers the resolver passes in `Program.costlyViewAPIs`, count separately: reading a tree that nests them more than 12 deep, through child views or written out, traps with `containersNestedTooDeeply`. `costlyContainerAPIs` and `maximumCostlyContainerNesting` in `EngineBytecode` hold the list and the limit, which the extreme view test draws at its maximum. A `Form` holds at most 200 rows, `maximumFormRows`, and reading one with more traps with `formTooLarge`. `FormRowRole` decides which nodes are rows: inside a `Form`, conditionals, `ForEach` and the APIs in `Program.formRowGroupAPIs` (`Group`, `Section`, `DisclosureGroup` and the async image, whose content and placeholder are counted though only one shows at a time) pass row position to their children, a node whose first argument is one view, such as a modifier, passes it to that view, and any other node in row position is one row whose children are not, so a picker's options and a row's parts are not counted. The limit exists because a grouped form's first layout grows with the square of its rows: 300 rows took 0.8 seconds and 1,000 rows 8.5 seconds in SwiftUI itself. `TabView` was left out of the bindings because 20 nested took 7 seconds to lay out; 12 nested tab views, or 12 nested stacks, drew in about 0.3 and 0.15 seconds in a debug `dui render`, process start included, and a tab view whose tabs hold stacks nests 6 deep. 30 nested inline pickers took over 3 seconds to draw in a loaded test run, so pickers count too. On macOS, `ContentUnavailableView`, whose API numbers the resolver passes in `Program.unavailableViewAPIs`, counts on its own and traps past `maximumUnavailableViewNesting`, 4, with `unavailableViewsNestedTooDeeply`, because nested ones lay out in exponential time there: 4 drew in 0.14 seconds, 8 in 0.22, 10 in 0.54 and 12 in 7.3. Presentations are drawn side by side at the root, so they cannot be counted here; the compiled program traps with the same reason when one is presented 12 levels deep. Each view layout records where its view was written, so a problem found while reading the tree reports, in `viewTreeProblemPosition`, the innermost view with a position on the way down. Reading a view stops at 130 levels or 20,000 nodes and becomes a trap, because `ViewNode` and SwiftUI both recurse over the tree on the host's stack, and a thread other than the main one has only 512 KiB. 130 is just above the deepest modifier chain the resolver allows. A `Button` inside a `Button`, or a link inside a link's label, reached through a child view, traps here too, because the resolver can only see direct nesting; a `Button` inside a link's label is drawn.

### Drawing

`LibraryGeometry.swift` runs the rect members, `rectEqual` and the descriptions through CoreGraphics. `LibraryPaths.swift` appends path segments in place, copying a shared array first: every coordinate, radius, angle and corner size must be finite and within ±1e9, or the program traps with `invalidPathNumber`, and a path holds at most `maximumPathNumbers`, 80,000 numbers, about 26,000 segments, or it traps with `pathTooLarge`. Reading a `[Double]` view argument, kind `numbers`, checks every number the same way and counts it against `maximumDrawnPathNumbers`, 320,000 per tree; a stroke style's dash holds at most 256 entries. In a release build on this M1 Pro, one path of 1,000 segments drew its first frame in 3.2 ms, one of 10,000 in 6.5 ms and one of 26,000 in 22 ms with a longest main-thread stall of 8.8 ms; four paths of 26,000 segments, 104,000 in all, took 52 ms for the first frame with a longest stall of 13.4 ms, so the per-tree cap sits just above that. `ShapePaths.swift` serves custom shapes: reading a custom shape node replaces its second argument with a fingerprint, a hash of everything the closure reaches, so an unchanged shape keeps an equal node and the bridge's cache can key on it. `shapePath(action:in:)` runs `invokeShape` synchronously with the recorded closure and the rect SwiftUI chose, under its own budget of `maximumShapeSteps`, 200,000 steps. When it is called while an action or task is paused between slices, it parks the running stack with `saveStack`, and restores it, the step count, the view path, the transaction and the suspension afterwards, so the paused run continues as before. A trap returns a failure and draws nothing.

### Actions

A view can hold closures. Reading a view retains them in a table, and the previous table is released. A `ForEach` row is keyed by its element's id rather than its position, so its place, and the state of child views inside it, follow the element when rows are added or removed. `viewEnterKey` enters a view path keyed by that id, and in the action identity the row's id replaces its index. Each closure gets an id keyed by its place in the tree: the API of every node on the way down, the argument and element positions, and the branch of each conditional, which is SwiftUI's structural identity. The place is a 64-bit hash, mixed step by step as the tree is read through arguments that can hold an action, and only places that hold an action are looked up. The same place keeps its id across renders, and a new place gets an id never used before, so a stale closure from a button that left the tree runs nothing. Two places with the same hash in one render get separate ids. `beginAction` runs one through the generated `invokeAction` function, with a fresh step allowance.

### Bindings

A binding is one reference to a storage object of one of three kinds, told apart by its `function` field: a `@State` box (-1), a projection (-2), or a constant (-3). A projection holds the root box, or a constant, in its one reference slot, and in its raw slots the source position where it was made, followed by a path: a pair of an array's reference offset and an element index for every subscript, then the leaf's raw and reference offsets. Struct fields are flattened, so consecutive fields fold into one offset. `Bindings.swift` walks the path, checking each index against the array's count and trapping with `indexOutOfRange` as Swift's subscript does, and makes each array on the way unique before a write, so a copy of the state elsewhere keeps its value. Every step is bounds-checked: the root and each array on the way must be objects of the right kind, a reference offset must fall inside the storage or the array element, and the leaf must hold as many raw and reference slots as the read or write needs, or the access fails with `invalidViewArgument`. So no path, whatever the resolver emits, addresses memory outside its box: a binding through an object once read the object pointer as a string. A string binding also checks that its slot holds a string. Projecting a projection appends to its path, so a child that projects `$item.done` from `$items[index]` gets one flat path into the root. A constant holds its value and ignores writes, as `Binding.constant` does. The `binding` opcode, with an `extended` word naming a `BindingOperation`, makes projections and constants, reads, takes and stores a binding's value, and marks its root as being modified around a mutating call, as a box's access flag does; it runs in one non-inlined function, outside the dispatch loop's other cases.

A `Toggle`, `TextField`, `Slider` or `Stepper` binding argument is such a reference. A formatted `TextField` may also bind an `Int?` or a `Double?`, read as two raw slots, the presence flag and the value, and written back with nil as a flag of zero and a value of zero. Reading a view resolves each one to its leaf, retains its root in a second table with its kind and path, and gives it an id next to its current value, as `.boolBinding`, `.stringBinding`, `.intBinding` or `.doubleBinding`. The id is keyed by the control's place in the tree, the same structural identity actions use, plus the root and the path, so two controls bound to the same state get different ids and a harness or the bridge can tell them apart, a control keeps its id across renders while it stays bound to the same place, and a control whose binding now names another place gets a new id. A constant's id is keyed by its place alone. A number binding whose value is beyond ±1e9 stops the tree with `invalidViewArgument`, as computed view numbers do, so a `Stepper` cannot step its value into an overflow inside SwiftUI. A closed range argument, such as `in: 0...10`, is a view node with API -10 holding its two bounds, which the compiler checks before building it and traps with `invalidRange` when the lower bound is above the upper one or is NaN, as Swift does, and its bounds get the ±1e9 check too. A new binding gets an id never used before, so a stale SwiftUI `Binding` from a view that left the tree cannot reach another view's state. `writeBinding` stores a value from the host into the leaf with an id. It ignores an id not in the current table, a value of the wrong kind, a constant, and a root being modified, and reports the memory limit after copying an array or storing a string. A write that arrives after an earlier event in the same batch shortened the array, so its index is out of range, traps with `indexOutOfRange` at the line where the projection was written, as `swiftc` traps in the binding's setter. A box can only be left mid-modification by a trap, which ends the session first, so that check is defensive, for when event handlers can pause. Reading a view also checks that each view object has a view layout and each binding has a box, so no other object is read as a view.

### UUID values

A `UUID` is two raw slots holding its 16 bytes in order, so copying, storing it in a struct, an array or `@State`, and comparing it never allocate, and an array of them is charged to the memory limit like any other raw elements. The `uuid` opcode, with an `extended` word naming a `UUIDOperation`, runs in one non-inlined function outside the dispatch loop's other cases: `random` fills both halves from the system generator and sets the version 4 and RFC 4122 variant bits, as `UUID()` does; `string` allocates the uppercase 36-character form; `parse` accepts exactly 36 bytes with dashes at offsets 8, 13, 18 and 23 and hex digits of either case elsewhere, and writes an optional. Printing one uses the same uppercase form.

### Library calls

The `library` opcode, with an `extended` word naming a `LibraryOperation`, its argument window and, for a call that changes an array in place, the array's slot, runs in one non-inlined function outside the dispatch loop's other cases, `performLibrary`, which splits by topic into text, number and array functions. The instruction names the result's raw and reference registers and the start of its arguments in each bank, laid out one after another in source order. Each operation calls the real Swift or Foundation function on the host, so parsing, searching, case mapping, formatting and rounding match a `swiftc` build exactly. It checks Swift's preconditions first and traps with Swift's message instead: a negative count or length, an empty or infinite random range, removing more elements than an array holds, a zero stride and a range whose lower bound is above its upper one. Results are heap objects charged to the memory limit, and an operation whose result size is known first, such as `String(repeating:count:)`, `Array(repeating:count:)`, a range copied into an array, a replacement or a concatenation, traps with `memoryLimitExceeded` before it allocates. Work that grows with the input is charged to the step limit, one step per 256 bytes, so a loop of searches over a long string stops at its limit. A step still cannot be interrupted, so one operation on a string near the memory limit takes as long as the host needs. Array operations read the element strides from the array itself, so they work for any element type: slices and reversed copies, concatenation, appending in place with the capacity doubling, shuffling with the system generator, `swapAt`, which returns before checking its indexes when they are equal, as Swift's does, and removing from either end. An `IndexSet` is an array of `Int` sorted without repeats, which `indexSetFromIntegers` builds. `findElement` searches an array for an element, or a pair whose key, at offset 0 of each element, equals a needle of a primitive kind: raw slots compared as integers, a `Double` compared with `==`, two raw slots of a `UUID`, or a string compared with Swift's `==`, and returns its index or -1, charging the bytes it read; sets and dictionaries look keys up through it. `trapDuplicateKeys` traps with Swift's message for a dictionary literal with a repeated key. `arrayRemoveAtOffsets` keeps the elements whose index is not in the set and `arrayMoveFromOffsets` puts the moved elements, in order, before the element that was at the destination, as SwiftUI's `remove(atOffsets:)` and `move(fromOffsets:toOffset:)` do; both skip offsets at or past the end, as conformance programs show `swiftc` builds do, and trap with `indexOutOfRange` on a negative offset or a destination outside `0...count`. A `swiftc` build traps on the destination too, while a negative offset trapped, aborted or ran on depending on the other offsets, so the engine always traps there.

### JSON

`LibraryJSON.swift` turns `Data` into the bytes Foundation reads and back, and runs `jsonDecode`: it parses the schema the resolver wrote, then decodes with Foundation's `JSONDecoder` on a thread with a 64 MB stack, waiting for it, because a recursive type decodes recursively and a test or `execute` thread has only 512 KiB. A `Decodable` host type reads a shape from the decoder's user info and calls the same container methods Swift's synthesized code calls, `decode`, `decodeIfPresent`, `allKeys` and unkeyed containers, so Foundation's rules decide every success and error. In an async function the resolver splits the call into `jsonDecodeStart`, a suspension and `jsonDecodeFinish`: the host takes the job with `takePendingDecode()`, runs it with `JSONDecodeJob.start` off the main thread, hands the result back with `completeDecode(_:)`, and builds the heap tape in steps with `prepareDecodedTape(entries:)`; `jsonDecodeFinish` decodes on the spot when no host took the job. The bytes are copied out of the VM array with one memory copy and narrowed on the decoding thread. Input over 8 MB, or whose size times 64 bytes would pass the memory limit's remaining room, traps with `memoryLimitExceeded` before Foundation sees it, because decoded values cost the host about that much per input byte before they are charged. An input of at most 256 bytes decodes inline, without a thread, both on the main thread and when `JSONDecodeJob.start` runs it, so a small decode in an async function costs no thread. The input's size is read from the VM array before its bytes are copied, so input over the limits is refused without a host copy. Each decode charges 1,000 steps, and `takeSliceCharge(from:)` takes them from the running slice's budget too, so a loop of small decodes rests like any loop. `[String: V]` is decoded through Foundation's own dictionary path, which leaves keys alone under `.convertFromSnakeCase`. The result is flattened into a tape of one raw number and one string per value, charged one step per entry and one per 256 input bytes, and allocated on the heap, so the memory limit covers it; entries without text share one empty string.

### Network

`Settings.swift` keeps one box per `@AppStorage` key in the machine's object state: `settingBox` returns the key's box, made on first use from the host's stored value when one of the right kind is there, otherwise from the program's default, so every view with that key reads and writes the same box, and `currentSettings()` reads each box's starting and current value for the session.

`ColorEquality.swift` runs `colorsEqual` for `==` on two `Color` values, which are view nodes: it walks both nodes' storage without building `ViewNode`s, so it touches no identity or node count, and finds them equal when their layouts have the same API and argument kinds and every number, string and nested node matches. Two that differ are different when either is a named color, a static value node; otherwise it traps with `colorsBuiltDifferently`, because SwiftUI compares the resolved components of colors built in different ways. `.white`, `.black` and `.clear` are the exception: SwiftUI finds them equal to colors built with the same components, so their static value nodes carry a second argument, and comparing one with a color that is not a named color traps too.

`LibraryNetwork.swift` runs the `URL` operations on Foundation's `URL`, `URL(string:)`, `host`, `host()`, `appending(path:)`, `appending(queryItems:)` and `appendingPathComponent(_:)`, builds Foundation's `URLComponents` for `url`, `string` and `host`, trapping with `invalidURLScheme` where Foundation would stop on an invalid scheme, keeps a request's headers as a flat array of names and values that `setValue(_:forHTTPHeaderField:)` replaces case-insensitively, and records a request: `networkStart` stores the URL, method, headers and body as the machine's pending request and returns its id, and the task then suspends. The host takes the request with `takePendingRequest()`, answers with `completeRequest(_:with:)`, and resumes the task; `networkFinish` reads the answer, or a cancellation, into a status, a body, the final URL and, for a failure, the index of its `URLError` code and Foundation's own description. The machine never touches the network or a policy.

### Dates

A `Date` is one raw slot with its `timeIntervalSinceReferenceDate`, so it copies, compares and sorts as a `Double` does, `==` included. `LibraryDates.swift` runs every date operation on the host's Foundation: reading the clock, conversions, `timeIntervalSince`, adding intervals, `description`, `TimeZone(identifier:)` and `(secondsFromGMT:)`, the `Calendar` calls, which rebuild a Foundation `Calendar` from the program's value, the current one or one of twelve identifiers with an optional time zone, and formatting with `formatted()`, date and time styles, `.dateTime` fields applied in order to `Date.FormatStyle.dateTime`, `.relative` and `.iso8601`. A `DateComponents` is fourteen optional `Int`s in a fixed order, read and written as raw slots. Calendar and format operations trap with `invalidDate` for a date that is not finite or more than 1e12 seconds from the reference date, a component beyond ±1e9 or an amount beyond ±1e9 for `date(byAdding:value:to:)`, because Foundation's behavior there is not known to be safe; `print` and `description` pass any value through. A view argument or binding of kind `date` gets the same ±1e12 check instead of the ±1e9 one. Each topic's function in the library chain returns `nil` for operations it does not own and reads no registers before it knows the operation is its own: a calendar function that built its `Calendar` first read an array argument of an unrelated operation as a string and crashed the host.

### Exclusive access

A box or global under a mutating call carries an access flag. Touching it during that call traps, matching Swift's "simultaneous accesses" failure. A storage object's flag is a mask of 16 raw and 16 reference slots, `modifiedSlots`: `boxBeginAccess` and `boxEndAccess` take the slots to mark in their `b` and `c` operands, all of them for a box, and only the property's own slots for an object of up to 16 of each, and each load or store tests its own slot's bit. Without this, a closure could read a value that was moved out for the call.

### Traps

Arithmetic overflow, division by zero, bad indexes, nil unwraps and invalid conversions all return `.trapped` with the source offset of the failing instruction. They never crash the host.

### Tasks

A task is a coroutine with its own stack. The `suspend` instruction, which `Task.sleep` compiles to, records how long to sleep and which register takes the result, and `run` returns `suspended`. The host then calls `suspendCurrentTask()`, which copies the frames and every register the stack uses into one storage object on the heap, so a sleeping task is charged to the memory limit, counted by leak tests and freed by `releaseAllValues`, and leaves the machine free for actions, renders and other tasks. `beginTask(_:allowingSteps:)` starts a task from its closure through the program's task invoker, or copies a saved stack back and writes into the result register whether the task was cancelled. Each run of a task gets the event's step allowance, and the step and call depth limits hold as in any run. `startTask` registers a new task and the host learns of it through `takeCreatedTasks()`; `cancelTask` marks a task cancelled, and `takeCancelledTasks()` tells the host to wake it. `Task.isCancelled` reads the task that is running, and is false outside one. Top-level code that awaits is task 0. At most 256 tasks, `maximumLiveTasks`, may be created and not yet finished at once, whether by `Task { }` or a `.task` the bridge starts; one more traps with `tooManyTasks`. Sleeps are clamped to between 0 and 1e18 nanoseconds, and a duration that is not finite traps with `invalidNumericConversion`. The machine never reads a clock; the host decides when a task wakes.

## Limits

| Limit | Default | Covers |
|---|---|---|
| Steps | 2 billion | Calls and backward jumps |
| Call depth | 100,000 | Nested calls |
| Memory | 1 GiB | Heap, both stacks, saved task stacks and unread printed output |
| Live tasks | 256 | Tasks created and not finished, sleeping or not |

## Actions of removed views

An action belongs to a place in the tree, and a render drops the actions of places that are gone. SwiftUI calls `onDisappear` after the render that removed the view, and other callbacks can cause further renders before it does, so the `Machine` keeps the closures of removed places in `removedActions`. Only an unattended action, `beginAction(_:allowingSteps:afterRemoval:)`, can still run one, so a late click on a removed button stays ignored. `ProgramSession` releases them when a batch of events holds no unattended action, and the list is cleared past 4,096 entries.

## Transactions

`withAnimation` compiles to a `requestAnimation` library operation, which turns the `Animation` value into a `ViewNode`, or a `requestPlainTransaction` for `withAnimation(nil)`, followed by a call of the closure. The first request since the last `takeTransaction()` wins, and `ProgramSession` takes it after each batch, so the bridge publishes the whole batch's tree in that transaction. The machine does not track which state each change touched.

## Files

- `Machine.swift`: the dispatch loop, stacks, frames, limits, value printing.
- `LibraryGeometry.swift`, `LibraryPaths.swift` and `ShapePaths.swift`: drawing, as above.
- `StyleNesting.swift`: the nesting a custom style's body adds around the styled view: reading a style node counts the receiver's deepest nesting and the body's, and the sum must stay within each depth limit, because SwiftUI draws the body around the receiver's parts.
- `ControlNesting.swift`: the rule for buttons and links while reading a view tree: a `Button` inside a `NavigationLink`'s label is drawn, as in `swiftc`, while a `Button` inside a `Button` and a link inside a link's label trap with `nestedButton`.
- `Bindings.swift`: binding storage kinds, projection paths, and the reads and writes through them.
- `UUIDValues.swift`: making, formatting and parsing `UUID` values.
- `LibraryCalls.swift`: the `library` instruction's registers, step charging and result helpers.
- `LibraryText.swift`: string operations, number parsing and `String(format:)`.
- `LibraryNumbers.swift`: rounding, math functions, random values and number formatting.
- `LibraryArrays.swift`: slices, concatenation, shuffling, swapping, removal, repeated arrays, ranges, strides and the element search behind sets and dictionaries.
- `LibraryDates.swift`: the clock, dates, time zones, calendars and date formatting.
- `LibraryJSON.swift`: `Data` conversions and JSON decoding.
- `LibraryNetwork.swift`: `URL` operations and the request records a host answers.
- `ColorEquality.swift`: `==` on two `Color` values, read from their storage.
- `LoadedImage.swift`: decoding a loaded image with ImageIO under the pixel caps, charged to the decoded-image budget for its rows padded to 64 bytes, and refused when the decoded image holds wider rows or more bits per pixel than it was charged for.
- `ViewNode.swift`: the view tree handed to the bridge, and `BatchTransaction`.
- `Tasks.swift`: task records, starting, suspending, resuming and cancelling tasks, and the task library operations.
- `DescribedValues.swift`: printing structs, enums and `any Error` values.
- `Transactions.swift`: the library operations behind `withAnimation`, and `takeTransaction()`.
- `Heap.swift`: object layouts, allocation, reference counting, and the set of class objects freed at teardown.
- `Objects.swift`: class objects, identity and the environment stack.

`checkSliderStep` traps with `invalidSliderStep` for a step SwiftUI cannot take, and `durationTime` formats `Duration.seconds` with `.time(pattern:)` for seconds within ±1e9, and traps with `invalidNumericConversion` beyond that.
