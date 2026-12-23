# Architecture

Paper Plane compiles supplied Swift source to bytecode inside the host process. The VM runs the bytecode. A bridge built with the host turns view nodes into SwiftUI views. The host can load new programs without invoking `swiftc` on their source.

## Library boundary

[Engine](../Sources/Engine/Engine.md) runs programs without a UI. [PaperPlane](../Sources/PaperPlane/PaperPlane.md) exports that API and the SwiftUI bridge, and connects a session to a live model. [PaperPlaneAgent](../Sources/PaperPlaneAgent/PaperPlaneAgent.md) connects a language model to `Engine` without depending on a provider or on the bridge, and carries the [skill](../Sources/PaperPlaneAgent/PaperPlaneAgent.md#the-skill) that teaches the model to write cards. None of them needs an executable, test harness or snapshot target. The [standalone Swift package](../Integration/Standalone/Package.swift) exercises `Engine` and `PaperPlane` from outside the root package. Its [inline card](../Integration/Standalone/Sources/ViewHost/InterpretedCard.swift) demonstrates session ownership and error handling. The showcase is another example host.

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
    paperplane --> agent["PaperPlaneAgent"]
    showcase["PaperPlaneShowcase"] --> library["PaperPlane"]
    showcase --> agent
    agent --> engine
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
| `EngineDiagnostics` | Typed diagnostics and offset-to-line mapping | [Guide](../Sources/EngineDiagnostics/EngineDiagnostics.md) |
| `EngineBytecode` | Instruction set and compiled `Program` format | [Guide](../Sources/EngineBytecode/EngineBytecode.md) |
| `EngineIR` | Typed tree shared by resolve and compile | [Guide](../Sources/EngineIR/EngineIR.md) |
| `EngineParse` | `ParsedSource` from single- or multi-file source, safety checks, and top-level boundary scanning for streaming | [Guide](../Sources/EngineParse/EngineParse.md) |
| `EngineResolve` | `ResolvedProgram`, with every name and type settled | [Guide](../Sources/EngineResolve/EngineResolve.md) |
| `EngineCompile` | `Program` bytecode from the typed tree | [Guide](../Sources/EngineCompile/EngineCompile.md) |
| `EngineVM` | `Machine`, which runs a `Program` | [Guide](../Sources/EngineVM/EngineVM.md) |
| `Engine` | Public API over all stages (single-file, multi-file, and `StreamingCompiler`), the network policy and transport, the capability grants and providers, and the image loads behind `AsyncImage` | [Guide](../Sources/Engine/Engine.md) |
| `PaperPlane` | Public SwiftUI library and session-to-model setup | [Guide](../Sources/PaperPlane/PaperPlane.md) |
| `EngineSwiftUI` | `InterpretedView`, which turns a `ViewNode` into SwiftUI | [Guide](../Sources/EngineSwiftUI/EngineSwiftUI.md) |
| `Capabilities` | The stub module programs import for host capabilities, real Swift that `swiftc` builds link; the engine never runs it | [Guide](../Sources/Capabilities/Capabilities.md) |
| `ViewSnapshot` | PNGs of SwiftUI views for tests and `paperplane render` | [Guide](../Sources/ViewSnapshot/ViewSnapshot.md) |
| `EngineHarness` | `LiveProgram`, which shows a running program in a live window and times real interactions, for tests, `paperplane bench`, `paperplane time` and `paperplane perf` | [Guide](../Sources/EngineHarness/EngineHarness.md) |
| `BindingGenerator` | Reads `.swiftinterface` files and writes the API table and bridge | [Guide](../Sources/BindingGenerator/BindingGenerator.md) |
| `bindgen` | The command that regenerates the bindings | [Guide](../Sources/bindgen/bindgen.md) |
| `PaperPlaneHost` | A minimal SwiftUI app that runs programs in the iOS simulator for `Scripts/run-ios.sh` and `Scripts/test-ios.sh` | [Guide](../Sources/PaperPlaneHost/PaperPlaneHost.md) |
| `PaperPlaneShowcase` | Example macOS and iOS app with sidebar demos of macOS host fit, capabilities, Canvas, Charts, multi-file libraries, streaming, and `Examples/` | [Guide](../Sources/PaperPlaneShowcase/PaperPlaneShowcase.md) |
| `IOSDriver` | Finds controls through the accessibility tree and presses and types into them, inside `PaperPlaneHost` and inside `swiftc` builds of the same program, so `Scripts/test-ios.sh compare` compares the two in the simulator | [Guide](../Sources/IOSDriver/IOSDriver.md) |
| `TestBootstrap` | A C target linked into the test targets whose load-time constructor lifts the typed chain budget before any test draws | [Guide](../Tests/TestBootstrap/TestBootstrap.md) |
| `paperplane` | Validates, executes, renders and benchmarks programs, and packages design systems | [Guide](../Sources/PaperPlaneCLI/PaperPlaneCLI.md) |
| `BindingGeneratorTests` | Generator rules, and drift from the SDK | [Guide](../Tests/BindingGeneratorTests/BindingGeneratorTests.md) |
| `EngineTests` | Heap, resume, limit and hostile-input tests | [Guide](../Tests/EngineTests/EngineTests.md) |
| `ConformanceTests` | Differential tests against `swiftc` | [Guide](../Tests/ConformanceTests/ConformanceTests.md) |

## Generated bindings

At development time, `bindgen` reads the macOS and iOS SDK interfaces for `SwiftUICore`, `SwiftUI` and `Charts`. It generates an API table for the resolver and Swift calls for the bridge. The host build compiles those calls ahead of time. A program can combine the available APIs at runtime. Adding a new native API requires updating the bindings and rebuilding the host.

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

The bridge erases each `NodeView` once at the root. Inside that boundary, `build(node, tokens, sink)` in [ViewSinks.swift](../Sources/EngineSwiftUI/ViewSinks.swift) asks the generated `chainStep` to classify the node. A leaf goes to `buildLeaf`. A modifier walks its receiver and applies the modifier to the typed result through a `ModifierSink`.

For example, SwiftUI receives `Text("a").padding().opacity(0.5)` as a nested `ModifiedContent` value inside one `AnyView`. See [bridge stack limits](../Sources/EngineSwiftUI/EngineSwiftUI.md#bridge-stack-limits) for where a chain is split.

## Capabilities

A capability is how a program reaches something outside itself that the host owns, such as the user's location (`Location`), host-injected keyed data (`HostData`), or host actions with or without a reply (`Host`). Each one follows the same shape, set by `Location` in round 45, so a new capability copies it rather than inventing another:

1. **Stub module.** Its public surface goes in `Sources/Capabilities`, the one module every capability shares, so a program writes `import Capabilities` once. The surface is narrow, async and throwing where the host may refuse or wait, with struct initializers left internal so a program cannot make up a result. The stub's implementation answers from fixtures in environment variables (`PAPER_PLANE_LOCATION_FIXTURE`, `PAPER_PLANE_HOST_DATA_FIXTURE`, `PAPER_PLANE_HOST_FIXTURE`), and is what a `swiftc` build of a program runs. It suspends once before answering, as a real provider does and as the engine always does, so tasks interleave the same way in both builds, and its fixture parsers and the engine's fixed providers are held to the same table of good and malformed fixtures by tests.
2. **Resolver table.** `EngineResolve/ResolveCapabilities.swift` declares the same surface as data, builds the engine's types from it, and lowers each call to a library start, a suspension and a library finish, like a network request. `capabilityInterfaceMatchesTheStub` parses the stub's public declarations with SwiftSyntax and fails when they differ from the table, including each error's English description. The capability's names exist only with `import Capabilities`, a program type of the same name shadows them, and the module-qualified spelling, the frameworks behind the capability (`CoreLocation`, `MapKit`) and every member the table lacks are rejected with a diagnostic naming the supported call.
3. **Provider and grant.** The host implements a provider protocol (`LocationProvider`, `HostDataProvider`, or `HostProvider`) with its async method(s) and an optional `answerAvailableAtOnce()`, which defaults to `nil` and which a fixture provider implements to answer on the main actor without waiting, and passes it with a grant in `CapabilityAccess` to `ProgramSession(capabilities:)` or `execute(capabilities:)`. The default grants nothing. An answer given at once, and a refusal, are stored at the call and resume the task after one turn of the session's clock, and a cancel that lands during that turn wins, because the stub yields, then checks for cancellation, then answers; an answer the provider returns later, from off the main actor, counts as arrived once stored and wins over a cancel handled after it. Otherwise the session asks the provider off the main actor, at most `maximumConcurrentRequests` at once and `maximumRequestsPerMinute` a minute per session, with a timeout on the session's clock, and delivers the answer as a `resumeTask` event, so the result reaches program state inside a batch. Engine targets never link the system framework: a test fails on a `CoreLocation` or `MapKit` import or a `CL` or `MK` type in them, as one does for AppKit.
4. **Refusal record.** Without a grant or a provider, or past a limit (including payload size limits for `HostData` and `Host`), the program gets the capability's own failure (`Location.Failure`, `HostData.Failure` or `HostFailure`), and the host gets a typed `CapabilityRefusal` through `capabilityRefused` and `capabilityRefusals`, so it can show its own prompt and decide whether to grant and retry. Errors a provider throws reach the program only as those fixed failures, so nothing about the host leaks through error text.
5. **Harness fixture.** `Conformance/capability-fixtures.json` maps a conformance program to its fixture. The harness builds the stub once into a static library, links it only into programs that import it, sets the fixture in the `swiftc` build's environment and grants the engine a `FixedLocationProvider` with the same fixture; a program not listed is denied in both. `Conformance/host-fixtures.json` does the same for `HostData` and `Host`. Every program a capability accepts is compared that way, and the iOS `accepted` slice passes the same fixtures to `paperplane run` and `PaperPlaneHost`.

A host can describe its data and actions in a [manifest](../Sources/Engine/Engine.md#host-manifest). The compiler then rejects a literal name the manifest lacks, and the session checks the JSON in both directions. `Host.call` runs only after the host's `approve` returns true, unless the manifest says the action needs no approval.

Before granting a program both location and network, a host must decide that the user agrees to the program's allowed hosts learning where they are, because the engine cannot stop a granted program from sending a fix to a host its network grant allows. What the engine guarantees is that no location reaches a program without a grant, that grants and limits are per session, that the timestamp is the provider's, and that a host can coarsen what the program sees in its provider, as `CoarseLocationProvider` rounds the coordinate and raises the accuracy.

## Design-system packages

[The CLI importer](../Sources/PaperPlaneCLI/PaperPlaneCLI.md#import-a-design-system) packages Swift sources and resources. The host loads the resulting folder. The interpreter compiles the imported modules with the program.

```mermaid
flowchart LR
    spm["SwiftPM package"] --> add["paperplane add --spm<br/>dump-package, copy, check"]
    add --> folder["Name.paperplane<br/>package.json, Modules/Name/Sources, Resources"]
    folder --> load["DesignSystemPackage(contentsOf:)<br/>loadModuleResources"]
    load --> compile["compileProgram(files:packages:)<br/>modules the program imports"]
    compile --> session["ProgramSession, ProgramModel<br/>PackageResourceSet to the bridge"]
```

Each library target becomes a module. An importing file sees only public declarations. Inside a module, `bundle: .module` resolves that module’s strings, colors and images. See [module resolution](../Sources/EngineResolve/EngineResolve.md#modules) and [package resources](../Sources/EngineResolve/EngineResolve.md#package-resources).

## Design decisions

### Resolve before execution

The [resolver](../Sources/EngineResolve/EngineResolve.md) settles names, types and overloads before the VM runs. Speculative overload checks roll back their changes. The compiler specializes generic data types and functions for the concrete types in use. Generic view content uses erased closures so the caller can supply a view for each placement.

The goal is to reject programs whose behavior the engine cannot match. See [supported Swift and known limitations](SupportedSwift.md) for current gaps and [accepted differences](AcceptedDivergences.md) for the approved cases.

### Keep execution on the main actor

The [VM](../Sources/EngineVM/EngineVM.md) stores struct fields in consecutive registers. Copying a struct copies its slots. A class instance is a reference to a heap object. Separate numeric and reference registers keep numeric operations out of reference counting.

Each machine runs on one thread. The engine slices long work so the host can process input. The host supplies asynchronous services through capabilities. [Sessions](../Sources/Engine/Engine.md#manage-a-session) schedule events, task wakes and timer ticks.

### Preserve SwiftUI state

The engine tracks writes to `@State` and `@Observable` storage and rejects non-`@Observable` classes in views, so every value `body` reads stays covered. Events run in delivery order. In a windowed session, binding writes and unattended actions wait for SwiftUI's next pass, while clicks and key presses render after their batch. A windowless session rebuilds after each batch. [Update ordering](../Sources/EngineSwiftUI/EngineSwiftUI.md#update-ordering) describes binding setters, animation groups and lifecycle events.

Rows start eager. For eligible closures and hosts, SwiftUI realizes rows on demand. A lease ties row state to SwiftUI storage. The bridge checks the session, site and generation before reusing a row. See [row identity](../Sources/EngineSwiftUI/EngineSwiftUI.md#row-identity).

### Separate host UI from program UI

On macOS, the bridge draws program navigation and presentations inside the host view. On iOS, the session chooses native or contained presentation before the first render. The VM and bridge must agree because the choice changes how dismissal and navigation bindings work. [Drawing and presentation safeguards](../SECURITY.md#embedding-untrusted-views) cover the two boundaries.

### Delegate layout and drawing

SwiftUI lays out controls. A geometry reader sends measured sizes back through a later update. The bridge uses hand-written adapters for APIs the generator cannot express, including generic Charts modifiers and drawing callbacks that invoke the VM. Shape and canvas callbacks run synchronously under work budgets. See [drawing resolution](../Sources/EngineResolve/EngineResolve.md#drawing) and [bridge implementations](../Sources/EngineSwiftUI/EngineSwiftUI.md#files).
