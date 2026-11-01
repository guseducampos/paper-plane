# Architecture

Dynamic UI runs agent-written Swift inside a host app with no compile step. Source moves through five stages. Four exist today; the bridge stage, which will render real SwiftUI, does not.

## Pipeline

```mermaid
flowchart LR
    source["Swift source"] --> parse["EngineParse<br/>checks limits, parses"]
    parse -->|"syntax tree"| resolve["EngineResolve<br/>names and types"]
    resolve -->|"typed IR"| compile["EngineCompile<br/>lowers to bytecode"]
    compile -->|"Program"| vm["EngineVM<br/>runs bytecode"]
    vm --> output["printed output"]
    vm --> trap["runtime trap"]
    parse -. "rejected" .-> diagnostics["typed diagnostics"]
    resolve -. "rejected" .-> diagnostics
    compile -. "rejected" .-> diagnostics
    vm -. "future" .-> bridge["Bridges<br/>SwiftUI, Charts"]
```

Each stage hands the next one a simpler form, and the syntax tree is gone before anything runs. Nothing after `EngineResolve` depends on SwiftSyntax.

## Target dependencies

Arrows point from a target to what it depends on, as declared in `Package.swift`.

```mermaid
flowchart TD
    dui["dui"] --> engine["Engine"]
    engine --> parse["EngineParse"]
    engine --> resolve["EngineResolve"]
    engine --> compile["EngineCompile"]
    engine --> vm["EngineVM"]
    engine --> diagnostics["EngineDiagnostics"]
    resolve --> parse
    resolve --> ir["EngineIR"]
    resolve --> diagnostics
    compile --> ir
    compile --> bytecode["EngineBytecode"]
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
| `EngineDiagnostics` | Typed diagnostics and offset-to-line mapping | [README](../Sources/EngineDiagnostics/README.md) |
| `EngineBytecode` | Instruction set and compiled `Program` format | [README](../Sources/EngineBytecode/README.md) |
| `EngineIR` | Typed tree shared by resolve and compile | [README](../Sources/EngineIR/README.md) |
| `EngineParse` | `ParsedSource` from source text, after safety checks | [README](../Sources/EngineParse/README.md) |
| `EngineResolve` | `ResolvedProgram`, with every name and type settled | [README](../Sources/EngineResolve/README.md) |
| `EngineCompile` | `Program` bytecode from the typed tree | [README](../Sources/EngineCompile/README.md) |
| `EngineVM` | `Machine`, which runs a `Program` | [README](../Sources/EngineVM/README.md) |
| `Engine` | Public API over all stages | [README](../Sources/Engine/README.md) |
| `dui` | Command-line tool: `run`, `check`, `bench` | [README](../Sources/dui/README.md) |
| `EngineTests` | Heap, resume, limit and hostile-input tests | [README](../Tests/EngineTests/README.md) |
| `ConformanceTests` | Differential tests against `swiftc` | [README](../Tests/ConformanceTests/README.md) |

## SwiftSyntax frameworks

SwiftSyntax compiles slowly, so `Scripts/build-swiftsyntax-frameworks.sh` builds it once into static XCFrameworks under the gitignored `Vendor/SwiftSyntax/<version>`. `Package.swift` consumes them as binary targets. Setting `DYNAMIC_UI_SWIFTSYNTAX_FROM_SOURCE` uses the pinned source package instead.

## Decisions that shape everything

- **Static types only.** Every name, overload and type is settled before anything runs, so the VM needs no runtime type checks.
- **Values are flattened.** A struct is a run of registers, not an object. Copying a struct copies slots, which gives value semantics without allocation.
- **Two register banks.** Numbers go in a raw bank and heap references in a reference bank, so numeric code never touches reference counts.
- **Single-threaded VM.** Reference counts are non-atomic, and long programs run in short slices instead of on other threads.
- **Rejection over divergence.** A program the engine cannot match exactly gets a diagnostic. It never runs with different behavior.

## Not built yet

- SwiftUI and Swift Charts bridges, and `@State`
- Protocols, generics, result builders, classes
- `async`/`await` coroutines; pausing and resuming already exist in the VM
- Incremental parsing for streaming
