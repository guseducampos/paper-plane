# Paper Plane

Paper Plane interprets agent-generated Swift and renders real SwiftUI inside a host app without compiling the program with `swiftc`. Build the interpreter first. `PaperPlaneAgent` connects a model to it without depending on a provider. Chat UI belongs to hosts. Prioritize SwiftUI, Swift Charts, state, API calls and location. Keep the engine independent of the showcase and usable from macOS and iOS hosts.

## Toolchain

Use SwiftPM, Swift 6.4 in Swift 6 language mode, Xcode 27, macOS 26+ and iOS 26+. Check `swift --version`. If it is older, point `DEVELOPER_DIR` at Xcode 27's `Contents/Developer`.

SwiftSyntax is the only dependency. Use the version pinned in `Package.swift`. Run `Scripts/build-swiftsyntax-frameworks.sh` once before testing and again after compiler or SwiftSyntax updates. Debug builds from source fail compile-time tests.

When the pinned frameworks are installed, prefix **every** `swift build`, `swift test` and `swift run` with `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1`. Each agent command starts a fresh shell. Switching modes rebuilds the engine.

```sh
PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift test
PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift run paperplane check <file.swift>
PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift run paperplane run <file.swift>
PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift run paperplane render <file.swift> <image.png>
```

Run builds and tests one at a time. Keep simulator products in `.build/ios`. Run [iOS checks](Docs/Development.md#ios-simulator) separately from `swift test`.

After each Xcode update, set `macOSSDKVersion` in `Package.swift` to the installed SDK and regenerate bindings with `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift run bindgen`. Commit the deterministic output. Never edit files under `Generated/` by hand.

## Architecture

Keep each stage in a separate SwiftPM target with one-way dependencies. Keep AppKit and capability frameworks out of engine targets, and SwiftSyntax out of the VM and bridges.

1. Parse incrementally with SwiftSyntax. Stream complete declarations as soon as the root view is available.
2. Resolve names, overloads, implicit members, generics and protocol extensions statically. Never guess at runtime.
3. Compile resolved code to bytecode and discard the syntax tree.
4. Execute in a VM with heap frames that can suspend and resume.
5. Generate SwiftUI, Charts and Foundation bridges from SDK interfaces. State the reason for each hand-written bridge.

The root is `struct ContentView: View`, constructible without arguments. Preserve file privacy, module visibility, unique names across modules and file-attributed diagnostics. Ignore `#Preview` in non-entry libraries. Keep generated views brand-neutral and resolve semantic styles through design tokens. Apply the same dialect and isolation rules to design-system packages.

## Language contract

- Every accepted program must compile with `swiftc` and behave the same, subject only to the [accepted differences](Docs/AcceptedDivergences.md). Reject anything else the engine cannot match. No exception relaxes Swift validity.
- Read or reject every part of each syntax node, including modifiers, attributes, effects, generics and initial values. Never silently skip syntax, API names or arguments.
- Return typed diagnostics with line, column, unsupported item and a supported alternative when one exists. Tests assert on fields. Validation succeeds only when the program can render as written.

## State and rendering

- Let SwiftUI handle layout, diffing and controls. Preserve structural identity through branches, loops and content placement. Key state by view position and release it when its identity leaves the tree.
- Support `@State`, `@Binding`, `@Observable`, `@Environment` and result builders. Track every value read by `body`. Keep classes without `@Observable` unreachable from views.
- Run events in delivery order. Rebuild the tree and all leased rows once per SwiftUI update. Preserve binding setter timing, animation transactions and lifecycle order. A windowless session rebuilds after each batch.
- Keep rows eager unless the resolver proves them safe to defer and the host supports on-demand rows. Preserve lease generations, capture comparisons and per-turn budgets.
- Before changing erased generic views, lazy rows, update timing or navigation, check the [approved cases and their tests](Docs/AcceptedDivergences.md). Record any newly approved difference with a reproducing program.

## Concurrency

Run program code on the main actor. Never move a `Machine` across threads. Run `body` synchronously. Suspend coroutines at `await`, honor cancellation and slice long work by steps. The host supplies the clock for sleeps and timers (one wake and batch per tick) and performs heavy or parallel work through capabilities.

Support `async`/`await`, `try`, `.task`, `Task { }` and `Task.sleep`. Accept async code only where Swift runs it on the main actor. Diagnose other executors, `actor`, `nonisolated`, `TaskGroup` and `DispatchQueue`.

## Capabilities and safety

Treat every program as untrusted, including model output influenced by external content.

- Deny capabilities and network access by default. Grant per program through narrow async APIs. Follow the [capability contract](Docs/Architecture.md#capabilities) for stubs, resolver checks, providers, typed refusals and shared fixtures. The host owns permission prompts. Never expose host secrets to program code. Keep `SecureField` excluded until secure entry is a host capability.
- Block file, process and dynamic-loading access. Isolate resources, settings and credentials from the host. Allow a package only its own module resources. Programs may read the time and use the host locale and time zone through date formatting. Never expose their identifiers.
- Check every request and redirect against the host's [network policy](Sources/Engine/Engine.md#network) before transport. Require HTTPS and an allowlisted ASCII host. Reject userinfo and host-owned headers. Require exact entries for address literals and `localhost`. Isolate sessions and cap request size, response size, duration, concurrency and rate. Report typed refusals. Only the host can opt into exact HTTP loopback origins.
- Never open URLs from interpreted views. Forward requests to the host. Contain navigation and presentations on macOS. On iOS, use `.contained` when untrusted UI shares a window with trusted controls. Preserve presentation and nesting limits.
- Bound steps, stack depth, memory and layout work. Keep shape and canvas callbacks pure and budgeted. Reject new side-effecting calls there and prevent model reentry. No input may crash the host or hang the main thread. Never use force unwraps, `try!` or `fatalError` on input paths.

## Performance

For a 500-line program on an M1 Pro, parse, resolve and compile within 10 ms. Process each streamed chunk within 16 ms. Keep main-thread stalls within 16 ms, including during network calls.

Avoid existentials, `Any` and per-instruction allocations on VM hot paths. After every `Machine.swift` change, run the VM benchmarks from a clean release build and `Scripts/check-vm-access-checks.sh`. Include release measurements, comparison base and load average with performance claims.

## Testing

- Start new language or API support with a failing program in the matching `Conformance/` subfolder. Use the harness to compare output and images against `swiftc`. Test the diagnostic for each unsupported variant.
- Add a regression test that fails without each bug fix. Make untestable behavior testable where possible and report any exception.
- Compare only deterministic results. Use fixed dates, sorted output (including JSON keys) and stub transports. Never reach the internet in tests. Test timers with `ManualClock` and a live window. Put main-actor engine suites inside `OneAtATimeOnTheMainActor`.
- Exercise every numeric API with extreme values, each new value type through every receiving API including controls, and each new container at extreme nesting. Add iOS-specific cases to the simulator suite.
- Report commands run and their results.

## Conventions

- Follow the [coding-round skill](.agents/skills/coding-round/SKILL.md) for code changes. Use independent read-only review for significant changes when available. Commit each meaningful piece of work as it lands.
- Never write code comments. Use clear names, small functions and structure. Leave existing comments alone unless a change makes them wrong.
- Update the [architecture overview](Docs/Architecture.md) and each affected target's `<Target>.md` in the same commit when responsibilities, limits or files change. Give new targets a diagram and exclude the document in `Package.swift`. Update references when moving files.
- Keep this file concise. Put project-wide rules here, workflow steps in the skill, and implementation details, experiments and troubleshooting in the relevant docs. Keep `CLAUDE.md` to its single `@AGENTS.md` import.

## Reference guides

Use these guides when you need clarification on how a part of the engine works.

| Topic | Guides |
|---|---|
| Builds, SDK updates, simulator | [Development](Docs/Development.md) |
| Syntax, language support, modules | [Parse](Sources/EngineParse/EngineParse.md), [Resolve](Sources/EngineResolve/EngineResolve.md), [Compile](Sources/EngineCompile/EngineCompile.md) |
| Execution, state, rendering | [VM](Sources/EngineVM/EngineVM.md), [SwiftUI](Sources/EngineSwiftUI/EngineSwiftUI.md), [Accepted differences](Docs/AcceptedDivergences.md) |
| Host integration, capabilities, agents | [Engine](Sources/Engine/Engine.md), [PaperPlane](Sources/PaperPlane/PaperPlane.md), [PaperPlaneAgent](Sources/PaperPlaneAgent/PaperPlaneAgent.md), [Capability contract](Docs/Architecture.md#capabilities) |
| Generated APIs, design systems | [Binding generator](Sources/BindingGenerator/BindingGenerator.md), [Packages](Docs/Architecture.md#design-system-packages) |
| Hot paths, speed or memory settings | [High-performance Swift skill](.agents/skills/high-performance-swift/SKILL.md) and [benchmarks](Benchmarks/Benchmarks.md) |
| Test harness and snapshots | [Conformance tests](Tests/ConformanceTests/ConformanceTests.md), [Harness](Sources/EngineHarness/EngineHarness.md), [Snapshots](Sources/ViewSnapshot/ViewSnapshot.md) |
