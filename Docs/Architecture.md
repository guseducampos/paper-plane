# Architecture

Paper Plane runs agent-written Swift inside a host app with no compile step. Source moves through five stages. The bridge stage renders real SwiftUI, and most of it is generated from Apple's interface files.

## Library boundary

[Engine](../Sources/Engine/Engine.md) runs programs without a UI. [PaperPlane](../Sources/PaperPlane/PaperPlane.md) exports that API and the SwiftUI bridge, and connects a session to a live model. Neither library needs an executable, test harness or snapshot target. The [standalone Swift package](../Integration/Standalone/Package.swift) exercises both products from outside the root package. The showcase is one example of a host.

## Pipeline

```mermaid
flowchart LR
    source["Swift source"] --> parse["EngineParse<br/>checks limits, parses"]
    parse -->|"syntax tree"| resolve["EngineResolve<br/>names and types"]
    resolve -->|"typed IR"| compile["EngineCompile<br/>lowers to bytecode"]
    compile -->|"Program"| vm["EngineVM<br/>runs bytecode"]
    vm --> output["printed output"]
    vm --> trap["runtime trap"]
    vm -->|"ViewNode"| bridge["EngineSwiftUI<br/>real SwiftUI views"]
    parse -. "rejected" .-> diagnostics["typed diagnostics"]
    resolve -. "rejected" .-> diagnostics
    compile -. "rejected" .-> diagnostics
```

Each stage hands the next one a simpler form, and the syntax tree is gone before anything runs. Nothing after `EngineResolve` depends on SwiftSyntax.

## Target dependencies

Arrows point from a target to what it depends on, as declared in `Package.swift`.

```mermaid
flowchart TD
    paperplane["paperplane"] --> engine["Engine"]
    paperplane --> bridge["EngineSwiftUI"]
    paperplane --> snapshot["ViewSnapshot"]
    paperplane --> harness["EngineHarness"]
    showcase["PaperPlaneShowcase"] --> library["PaperPlane"]
    host["PaperPlaneHost"] --> library
    host --> driver["IOSDriver"]
    library --> engine
    library --> bridge
    harness --> library
    harness --> engine
    harness --> bridge
    harness --> snapshot
    bridge --> vm
    engine --> parse["EngineParse"]
    engine --> resolve["EngineResolve"]
    engine --> compile["EngineCompile"]
    engine --> vm["EngineVM"]
    engine --> diagnostics["EngineDiagnostics"]
    resolve --> parse
    resolve --> ir["EngineIR"]
    resolve --> diagnostics
    resolve --> bytecode["EngineBytecode"]
    compile --> ir
    compile --> bytecode
    compile --> diagnostics
    vm --> bytecode
    parse --> diagnostics
    ir --> diagnostics
    parse --> syntax["SwiftSyntax frameworks"]
    resolve --> syntax
```

## Targets

| Target | What it builds | Doc |
|---|---|---|
| `EngineDiagnostics` | Typed diagnostics and offset-to-line mapping | [README](../Sources/EngineDiagnostics/EngineDiagnostics.md) |
| `EngineBytecode` | Instruction set and compiled `Program` format | [README](../Sources/EngineBytecode/EngineBytecode.md) |
| `EngineIR` | Typed tree shared by resolve and compile | [README](../Sources/EngineIR/EngineIR.md) |
| `EngineParse` | `ParsedSource` from single- or multi-file source, safety checks, and top-level boundary scanning for streaming | [README](../Sources/EngineParse/EngineParse.md) |
| `EngineResolve` | `ResolvedProgram`, with every name and type settled | [README](../Sources/EngineResolve/EngineResolve.md) |
| `EngineCompile` | `Program` bytecode from the typed tree | [README](../Sources/EngineCompile/EngineCompile.md) |
| `EngineVM` | `Machine`, which runs a `Program` | [README](../Sources/EngineVM/EngineVM.md) |
| `Engine` | Public API over all stages (single-file, multi-file, and `StreamingCompiler`), the network policy and transport, the capability grants and providers, and the image loads behind `AsyncImage` | [README](../Sources/Engine/Engine.md) |
| `PaperPlane` | Public SwiftUI library and session-to-model setup | [README](../Sources/PaperPlane/PaperPlane.md) |
| `EngineSwiftUI` | `InterpretedView`, which turns a `ViewNode` into SwiftUI | [README](../Sources/EngineSwiftUI/EngineSwiftUI.md) |
| `Capabilities` | The stub module programs import for host capabilities, real Swift that `swiftc` builds link; the engine never runs it | [README](../Sources/Capabilities/Capabilities.md) |
| `ViewSnapshot` | PNGs of SwiftUI views for tests and `paperplane render` | [README](../Sources/ViewSnapshot/ViewSnapshot.md) |
| `EngineHarness` | `LiveProgram`, which shows a running program in a live window and times real interactions, for tests, `paperplane bench`, `paperplane time` and `paperplane perf` | [README](../Sources/EngineHarness/EngineHarness.md) |
| `BindingGenerator` | Reads `.swiftinterface` files and writes the API table and bridge | [README](../Sources/BindingGenerator/BindingGenerator.md) |
| `bindgen` | The command that regenerates the bindings | [README](../Sources/bindgen/bindgen.md) |
| `PaperPlaneHost` | A minimal SwiftUI app that runs programs in the iOS simulator for `Scripts/run-ios.sh` and `Scripts/test-ios.sh` | [README](../Sources/PaperPlaneHost/PaperPlaneHost.md) |
| `PaperPlaneShowcase` | Example macOS and iOS app with sidebar demos of macOS host fit, capabilities, Canvas, Charts, multi-file libraries, streaming, and `Examples/` | [README](../Sources/PaperPlaneShowcase/PaperPlaneShowcase.md) |
| `IOSDriver` | Finds controls through the accessibility tree and presses and types into them, inside `PaperPlaneHost` and inside `swiftc` builds of the same program, so `Scripts/test-ios.sh compare` compares the two in the simulator | [README](../Sources/IOSDriver/IOSDriver.md) |
| `TestBootstrap` | A C target linked into the test targets whose load-time constructor lifts the typed chain budget before any test draws | [README](../Tests/TestBootstrap/TestBootstrap.md) |
| `paperplane` | Command-line tool: `run`, `check`, `bench`, `render`, `time` (with `--include` for multi-file programs, `--module` for modules a program imports and `--package` for design-system packages), and `add --spm`, which writes a `.paperplane` from a SwiftPM package | [README](../Sources/PaperPlaneCLI/PaperPlaneCLI.md) |
| `BindingGeneratorTests` | Generator rules, and drift from the SDK | [README](../Tests/BindingGeneratorTests/BindingGeneratorTests.md) |
| `EngineTests` | Heap, resume, limit and hostile-input tests | [README](../Tests/EngineTests/EngineTests.md) |
| `ConformanceTests` | Differential tests against `swiftc` | [README](../Tests/ConformanceTests/ConformanceTests.md) |

## Generated bindings

`swift run bindgen` reads `SwiftUICore`, `SwiftUI` and `Charts` interfaces of the macOS and the iOS SDK at development time and writes two committed files, which record which platforms have each API and compile for both: an API table for `EngineResolve` and a bridge for `EngineSwiftUI`. Calls into real SwiftUI must be compiled ahead of time, because the interpreter cannot compile anything while it runs. The API list is therefore fixed at build time, while programs stay free to change.

```mermaid
flowchart LR
    interface[".swiftinterface files"] --> bindgen["bindgen"]
    bindgen --> table["API table"]
    bindgen --> bridge["Bridge"]
    table --> resolve["EngineResolve checks each call"]
    resolve --> node["ViewNode with an API number"]
    node --> bridge
    bridge --> swiftui["Real SwiftUI"]
```

The bridge draws each `ViewNode` slot, a `NodeView`, as one SwiftUI value erased once at its root. `build(node, tokens, sink)`, hand-written in `ViewSinks.swift`, asks the generated `chainStep` what the node is: a view or container goes to the generated `buildLeaf`, which hands its typed value to the sink, and a modifier recurses into its receiver with a `ModifierSink` that applies the modifier, through the generated `applyModifier`, to whatever typed value comes back, so `Text("a").padding().opacity(0.5)` reaches SwiftUI as `ModifiedContent<ModifiedContent<Text, _PaddingLayout>, _OpacityEffect>` inside one `AnyView`. A chain is cut by an erased slot every 16 modifiers. A modifier with a view-valued argument, such as `overlay(_:)` or `background(_:)`, stays erased, drawn by the generated `erasedModifier` with each argument in its own slot, so nested arguments keep a small stack. Each distinct chain makes the runtime instantiate metadata it never frees, so `TypedChainBudget` charges every new chain for its modifier levels and draws chains past its budget erased; the generated `typeVariant` adds the style or shape a modifier switches on to the chain's signature. Since round 48 the default shape, `BridgeShape.typedChildren`, builds the up to 10 children of a container with one view builder typed in place, as nested `TupleView`s inside the container's own type, within regions of at most 16 nodes and 4 levels that the typed chain budget admits per shape signature; conditionals, `ForEach` rows, larger groups, special views and view-valued arguments stay erased `NodeView` slots, and a region the budget refuses is built in the round 46 shape, `BridgeShape.typed`, where children of a generated container are a fixed group of up to 10 `NodeView`s, each still erased and `Equatable`, and an indexed `ForEach` above 10. `PAPER_PLANE_TYPED_SLOTS=1` selects the round 46 shape for a process, and `BridgeShape.erased`, which `PAPER_PLANE_ERASED_BRIDGE=1` selects, keeps the earlier shape, where every node and every modifier is its own `AnyView` and children always sit in the indexed `ForEach`, for comparison and as a fallback.

## Capabilities

A capability is how a program reaches something outside itself that the host owns, such as the user's location (`Location`), host-injected keyed data (`HostData`), or host actions (`Host`). Each one follows the same shape, set by `Location` in round 45, so a new capability copies it rather than inventing another:

1. **Stub module.** Its public surface goes in `Sources/Capabilities`, the one module every capability shares, so a program writes `import Capabilities` once. The surface is narrow, async and throwing where the host may refuse or wait, with struct initializers left internal so a program cannot make up a result. The stub's implementation answers from fixtures in environment variables (`PAPER_PLANE_LOCATION_FIXTURE`, `PAPER_PLANE_HOST_DATA_FIXTURE`, `PAPER_PLANE_HOST_FIXTURE`), and is what a `swiftc` build of a program runs. It suspends once before answering, as a real provider does and as the engine always does, so tasks interleave the same way in both builds, and its fixture parsers and the engine's fixed providers are held to the same table of good and malformed fixtures by tests.
2. **Resolver table.** `EngineResolve/ResolveCapabilities.swift` declares the same surface as data, builds the engine's types from it, and lowers each call to a library start, a suspension and a library finish, like a network request. `capabilityInterfaceMatchesTheStub` parses the stub's public declarations with SwiftSyntax and fails when they differ from the table, including each error's English description. The capability's names exist only with `import Capabilities`, a program type of the same name shadows them, and the module-qualified spelling, the frameworks behind the capability (`CoreLocation`, `MapKit`) and every member the table lacks are rejected with a diagnostic naming the supported call.
3. **Provider and grant.** The host implements a provider protocol (`LocationProvider`, `HostDataProvider`, or `HostProvider`) with its async method(s) and an optional `answerAvailableAtOnce()`, which defaults to `nil` and which a fixture provider implements to answer on the main actor without waiting, and passes it with a grant in `CapabilityAccess` to `ProgramSession(capabilities:)` or `execute(capabilities:)`. The default grants nothing. An answer given at once, and a refusal, are stored at the call and resume the task after one turn of the session's clock, and a cancel that lands during that turn wins, because the stub yields, then checks for cancellation, then answers; an answer the provider returns later, from off the main actor, counts as arrived once stored and wins over a cancel handled after it. Otherwise the session asks the provider off the main actor, at most `maximumConcurrentRequests` at once and `maximumRequestsPerMinute` a minute per session, with a timeout on the session's clock, and delivers the answer as a `resumeTask` event, so the result reaches program state inside a batch. Engine targets never link the system framework: a test fails on a `CoreLocation` or `MapKit` import or a `CL` or `MK` type in them, as one does for AppKit.
4. **Refusal record.** Without a grant or a provider, or past a limit (including payload size limits for `HostData` and `Host`), the program gets the capability's own failure (`Location.Failure`, `HostData.Failure`, or `Host.Failure`), and the host gets a typed `CapabilityRefusal` through `capabilityRefused` and `capabilityRefusals`, so it can show its own prompt and decide whether to grant and retry. Errors a provider throws reach the program only as those fixed failures, so nothing about the host leaks through error text.
5. **Harness fixture.** `Conformance/capability-fixtures.json` maps a conformance program to its fixture. The harness builds the stub once into a static library, links it only into programs that import it, sets the fixture in the `swiftc` build's environment and grants the engine a `FixedLocationProvider` with the same fixture; a program not listed is denied in both. Every program a capability accepts is compared that way, and the iOS `accepted` slice passes the same fixtures to `paperplane run` and `PaperPlaneHost`.

Before granting a program both location and network, a host must decide that the user agrees to the program's allowed hosts learning where they are, because the engine cannot stop a granted program from sending a fix to a host its network grant allows. What the engine guarantees is that no location reaches a program without a grant, that grants and limits are per session, that the timestamp is the provider's, and that a host can coarsen what the program sees in its provider, as `CoarseLocationProvider` rounds the coordinate and raises the accuracy.

## Design-system packages

A host's own components, colors, images and strings come as a design-system package, interpreted like the program and never compiled:

```mermaid
flowchart LR
    spm["SwiftPM package"] --> add["paperplane add --spm<br/>dump-package, copy, check"]
    add --> folder["Name.paperplane<br/>package.json, Modules/Name/Sources, Resources"]
    folder --> load["DesignSystemPackage(contentsOf:)<br/>loadModuleResources"]
    load --> compile["compileProgram(files:packages:)<br/>modules the program imports"]
    compile --> session["ProgramSession, ProgramModel<br/>PackageResourceSet to the bridge"]
```

Each library target becomes a module (`SourceFile.module`): the program sees only its `public` declarations through `import`, as across Swift modules, and names stay unique across the program and its packages. `bundle: .module` in package code reaches the package's own strings, color sets and image sets, parsed when the package loads, and nothing of the host's; see `Sources/EngineResolve/EngineResolve.md` (Modules, Package resources) and `Sources/Engine/Engine.md`.

## SwiftSyntax frameworks

SwiftSyntax compiles slowly, so `Scripts/build-swiftsyntax-frameworks.sh` builds it once into static XCFrameworks under the gitignored `Vendor/SwiftSyntax/<version>`, with a macOS, an iOS simulator and an iOS device slice. `Package.swift` consumes them as binary targets when `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS` is set. Without it the package uses the pinned source package, which is what a clone and a package that depends on this one get.

## Decisions that shape everything

- **Static types only.** Every name, overload and type is settled before anything runs, so the VM needs no runtime type checks. Overloads are chosen by speculative probes, and every probe marks the resolver's lists and journaled tables and rolls them back to the mark, so its cost follows what it wrote rather than the size of the tables, and a budget bounds the probes of each top-level statement, field default and queued body, so a losing candidate leaves no declaration, queued body or diagnostic behind. The compiler refuses a call or closure whose values would land in registers laid out for another type, which only a resolver bug can produce.
- **Values are flattened.** A struct is a run of registers, not an object. Copying a struct copies slots, which gives value semantics without allocation. A class instance is one reference to a heap object holding its flattened fields.
- **Observation by rebuilding, once per SwiftUI update.** Program code runs batch by batch as SwiftUI and the user deliver it, and the whole tree is rebuilt once per SwiftUI update, which SwiftUI then diffs. A batch that changes state leaves the tree stale and writes `ProgramView`'s state under each new group's transaction, as a compiled `@State` change does; SwiftUI's next pass evaluates `ProgramView.body`, which renders the update there, so every `onAppear` of one update folds into one rebuild. A click or key press renders its update right after its batch and publishes it, so its render does not stretch SwiftUI's update; updates of binding writes, whose code runs inside SwiftUI's call to the setter, and of unattended actions render in the pass. A render that passes its place in the pass, an update whose pass came while a batch rested and whose next batch starts with a task resuming or a timer tick, an update with no tracked write, a host whose view never updates and a click or key press queued behind the update render outside the pass and publish as before; a host with no window renders after each batch. That shows an `@Observable` object's changes wherever SwiftUI would, because a class without `@Observable` cannot be reached from a view, so every value a `body` reads is tracked. An update whose changes were made under different transactions, such as one `withAnimation` and one plain change, from one action or from several, rebuilds once per group of changes, from the state each group left, and SwiftUI takes one tree per pass, each in its group's transaction, which is how SwiftUI applies and animates a compiled program's changes.
- **Lazy rows follow SwiftUI's storage.** A `ForEach` written directly in a lazy stack or grid, in a `List`, or in a `Form` on iOS (round 53), whose id and rows pass the resolver's check, compiles to a row closure and a lazy rows node instead of every row. The bridge hands SwiftUI a `ForEach` over computed ids, and each row SwiftUI realizes holds a lease in `@StateObject`, released exactly when SwiftUI drops the row's state; a batch builds the leased rows with the tree, and a row realized between batches is built on demand while SwiftUI lays out, like a custom shape's path but only while no batch runs, under a per-turn step and build-time budget, and joins the tree at the next batch; the bridge hands leased rows to their sites through observation, never inside the tree SwiftUI compares, because a changed input above a lazy `ForEach` halves how long SwiftUI keeps offscreen rows; scrolling runs no other program code, and a released row's state is freed directly. So an update costs the leased rows, not the data, and a lazy stack of 100,000 rows or a `List` of 10,000 draws; everything else stays eager. In a `List` or `Form` each row is a slot whose body is rooted in a one-child `Layout`, not `_UnaryViewAdaptor`, because the adaptor makes SwiftUI drop a row's state when its cell is reused, where compiled rows keep it (`Benchmarks/experiments/list-rows`). The [approved exceptions](AcceptedDivergences.md#lazy-rows) cover deferral and animation groups. They also cover fewer offscreen rows kept while rows are deferred, the scroll estimate SwiftUI shares across programs per row view type, and, since 2026-11-30, the state of a view inside a container in a `List` row, which a lease keeps where a compiled `List` drops it on cell reuse. Since round 54 the bridge's `ForEach` closure also captures a version that the VM bumps when the values the program's row closure captures differ from the previous render's, compared as SwiftUI compares them (`RowCaptures.swift`), because a compiled `ForEach` whose captures change keeps offscreen rows differently.
- **Two register banks.** Numbers go in a raw bank and heap references in a reference bank, so numeric code never touches reference counts.
- **Single-threaded VM.** Reference counts are non-atomic, and long programs run in short slices instead of on other threads.
- **Rejection over divergence.** A program the engine cannot match exactly gets a diagnostic. It never runs with different behavior.
- **Programs never touch the host window on macOS.** On iOS the owner chose native navigation and presentations: `NativeChrome.swift` draws them behind `#if os(iOS)`, and `ProgramSession(chrome: .contained)` keeps the engine-drawn ones for a host that must keep programs inside their bounds. The session owns the chrome because program code follows its stack's rules: on the native stack (round 56) `navigationDestination(isPresented:)` and `(item:)` are site nodes that `NativeDestinationSite` draws with SwiftUI's own modifiers, a binding that reads the state `NativeNavigationRegistry` takes at each publish and a close that runs as a `systemAction`, the path holds only the screens below the first state-driven one, a destination link above one draws a binding-driven push at its site, every pushed screen reads its views from a box the model updates at publish, and a nested screen's `dismiss()` asks the host to call SwiftUI's `DismissAction` after the batch instead of truncating. `ProgramModel` takes the chrome from the session and `ProgramView` draws with it; a native session drawn by an engine-drawn stack stops with `navigationChromeMismatch`. The engine still decides what a push does: a native stack lists the value cases its pushes would take, and a `NavigationLink(value:)` whose case is not listed gets a value of a type no destination takes, so SwiftUI pushes nothing, as it does for a compiled link with no destination (round 55). On macOS SwiftUI's navigation, toolbars and search reach the window that hosts the view, and sheets, alerts, dialogs and popovers block it, so they stay out of the generated bindings and the engine draws its own contained navigation and presentations inside the program's bounds. For inline chat cards, `ProgramView(cardSizing: .inlineCard)` stretches contained navigation stacks to the card's bounds pinned to top (while `.intrinsic` remains the default) and contained sheets/popovers wrap horizontally down to 260 pt wide.
- **The host's library does the work.** String, number, formatting and array library calls run as one `library` instruction that calls the same Swift or Foundation function on the host, after checking Swift's preconditions, so results match `swiftc` and no input can trap the host.

## Examples

`Examples/` holds ten small apps, each the minimum screen of a well-known SwiftUI app, with their first drafts, screenshots and a table of what each needed; see its [README](../Examples/Examples.md). An engine test keeps them validating and rendering. `Examples/census/` holds 40 ordinary prototypes, and `Scripts/census.sh [macos|ios]` counts how many check.

## Not built yet

- Swift Charts beyond marks over `Int`, `Double`, `String` and `Date` values, such as other plottable types and dates in series or `by:` modifiers, plus explicit axis value arrays, multiple `AxisMarks` and `String?`/range selections. Scale domains over written ranges of numbers or dates, numeric and calendar `.stride(...)` axis marks, `AxisValueLabel(format: .dateTime...)` and value selections of `Int?`, `Double?` or `Date?` are drawn by hand-written bridges, because their modifiers are generic over Charts protocols the generator does not read. `ScrollViewReader` is a real reader whose proxy the program reaches through hidden state at the reader's site, and adaptive grid columns are capped at 10,000 tracks by a layout around the grid
- Drawing and gestures beyond pure `Canvas`, sandboxed `MetalShaderView` and `.local` drag/spatial-tap gestures: paths, strokes, trims, custom `Shape` structs and `Canvas(opaque:)` with `GraphicsContext` (fills, strokes, `draw(Text, at:, anchor:)`, transforms, clipping, opacity and `drawLayer`) are drawn synchronously in the VM when SwiftUI lays them out, under shared step/number budgets and an LRU cache per fingerprinted value and size; `MetalShaderView(fragment:time:touch:parameters:)` (a pure GPU fragment view behind `import Capabilities`, governed by MSL validation and VM node/argument limits rather than host-data `CapabilityAccess`, whose `swiftc` stub renders a black placeholder) validates bounded MSL fragments statically and at runtime through `MetalShaderValidator`, caps nodes at `maximumMetalShaderNodes` (16) and parameters at 8 within `±1e9`, compiles on the fly via `MTLDevice.makeLibrary(source:)` with true-LRU pipeline, texture and frame caches, and renders into an offscreen BGRA8 texture on macOS and iOS without AppKit or UIKit; `.onTapGesture(count:coordinateSpace:perform:)`, `DragGesture` and `SpatialTapGesture` are bridged in `.local` coordinates through `ProgramEvent.gestureAction`. `GraphicsContext` images/symbols/filters/non-color shading, raw Metal compute/buffers/SwiftUI `ShaderLibrary` stitchable modifiers, and other gestures (`MagnifyGesture`, `RotateGesture`, composed gestures, non-`.local` coordinate spaces) stay out. `GeometryReader` keeps the last size SwiftUI reported as hidden state at its site, and the bridge's real reader writes a new size as a binding write on a later run-loop turn, at most once per display frame, so the tree is rebuilt once the size is known, and the content is first built only then; snapshots draw until the sizes settle
- Protocols and result builders in general, generic classes, class inheritance. Generic view structs and view functions over `View` type parameters are erased instead of specialized: each type parameter is a hidden thunk type holding a closure that builds views where the generic view places it, the content is wrapped only where Swift would infer the type parameter, and a program `swiftc` refuses is still rejected. Generic structs, enums and functions are specialized per use at resolve time, after each generic declaration is checked once against archetypes of its parameters. A view struct that mixes `View` and data type parameters is checked the same way, with erased content for its `View` parameters, and specialized late, while bodies resolve: each call infers its data types from the archetype initializer's parameter types and the argument types, each resolved once and reused by the call, and gets the specialization for those types, whose members are declared then and whose bodies join the queue of bodies to resolve. Besides `View` and the library protocols the resolver reads, the program's own protocols are supported without associated types, `Self` or inheritance other than `Sendable`: an existential is a synthesized enum with one case per conforming type, requirements dispatch through generated functions, and generic functions constrained to them are specialized per type; general result builders are not; classes are single final classes, observed through `@Observable`
- Sub-declaration incremental SwiftSyntax re-parsing and cached resolve/compile across edits: declaration-granularity streaming compilation is built (`TopLevelBoundaryScanner` in `EngineParse` + `StreamingCompiler` in `Engine`), which skips mid-declaration chunks, compiles completed top-level prefixes once `ContentView` closes (optionally against preloaded multi-file libraries), and reuses the cached program on `finish()`
