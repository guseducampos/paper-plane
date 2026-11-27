# Dynamic UI

An interpreter, written in Swift, that runs agent-generated Swift and SwiftUI source inside a host app and renders real SwiftUI views, with no compile step.

## Scope

- Build the interpreter first. The chat UI, agent integration and brand package format come later.
- Target macOS, and keep engine targets free of AppKit so an iOS host stays possible.
- Generated programs need SwiftUI, Swift Charts, state, API calls and location. Prioritize work that serves these.

## Toolchain

- Swift 6.4 with SwiftPM (`swift-tools-version: 6.4`), minimum macOS 26, and iOS 26 for an iOS host. Use Swift 6 language mode.
- Swift 6.4 ships with Xcode 27. If `swift --version` reports an older compiler, point `DEVELOPER_DIR` at Xcode 27's `Contents/Developer`.
- SwiftSyntax is the only dependency, pinned by `swiftSyntaxVersion` in `Package.swift`. Run `Scripts/build-swiftsyntax-frameworks.sh` once to build it into the gitignored `Vendor/SwiftSyntax/<version>`. The package requires those frameworks, and it uses the pinned source package instead when `DYNAMIC_UI_SWIFTSYNTAX_FROM_SOURCE` is set.
- Rerun that script after every compiler update and every version bump, because the frameworks ship compiled `.swiftmodule` files built by one exact compiler. `COMPILER` in the framework folder records which one.
- The script builds a macOS, an iOS simulator and an iOS device slice of each framework, about 9 minutes in all.
- Build the engine for the iOS simulator with `swift build --scratch-path .build/ios --triple arm64-apple-ios26.0-simulator --sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" --target Engine`. Keep iOS products in `.build/ios`, apart from the macOS build.
- Run one program in the simulator with `Scripts/run-ios.sh <file.swift> [image.png]`, and the iOS checks with `Scripts/test-ios.sh`, which is not part of `swift test`. Both build `DUIHost` for the simulator in release, assemble its `.app`, use the existing "iPhone 17" on iOS 27.2 (`DUI_IOS_DEVICE`, `DUI_IOS_RUNTIME`), boot it only if nothing is booted, and shut it down if they booted it. With `DUI_IOS_ALONGSIDE=1` they boot it beside another booted simulator, after checking that at least 1.5 GB of memory is free or inactive, address it by its UDID, and shut down only it. They never create, erase or delete a device, and never download a runtime. `Scripts/test-ios.sh compare` runs only the comparison with `swiftc` on iOS: each program in `Scripts/ios-programs/compared.json` is built with `swiftc` as a simulator app, both apps are driven by `IOSDriver` through their accessibility trees, and their output and screenshots must be identical. `DUI_IOS_ONLY=name,other` narrows it. Frames may differ by at most 16 pixels, because Liquid Glass bar buttons differ by a few pixels between two runs of one build. A program may list `noiseBands`, each `frame:top:bottom` in pixel rows, only where two runs of its `swiftc` build were measured to differ; a frame whose differences all lie in such a band passes as noise. `Scripts/test-ios.sh extreme` runs only the iOS extreme programs in `Scripts/ios-programs/extreme.txt`: containers and presentations nested 12 deep, 13 deep, which must stop, a fast stream of sheets, which must stop, and extreme values for the iOS-only number APIs. A new iOS-only API with a number parameter, or a new container, gets a program there. The whole script takes about 17 minutes, more than one capped command allows, so run it in slices: `accepted` (every `Accepted` program prints on iOS what the macOS engine prints, both granted the program's location fixture from `Conformance/capability-fixtures.json`), `sample` (the sample list and the examples validate for iOS and draw a first frame), `extreme`, `bench`, `resources` (the programs in `Scripts/host-resources` draw and print the same after the host's strings, asset catalog and image are added to `DUIHost.app`) and `compare`. `swiftc` results are cached in `.build/ios/native-cache`. The iPhone tools `idb` and `axe` cannot tap on this Xcode, because they look for `SimulatorKit` where Xcode 27 no longer keeps it, which is why the driver runs inside the apps.
- `Package.swift` does not read the filesystem to choose between them, because SwiftPM caches manifest results and would not notice a change.
- Do not build these frameworks with library evolution. It makes parsing 14x slower, which breaks the 10 ms target.
- Set `macOSSDKVersion` in `Package.swift` to the installed SDK after every Xcode update. `dui` records it as the SDK it was built with, because SwiftUI picks behavior by that version and SwiftPM's link would otherwise record the deployment target. A test fails when it falls behind.
- Regenerate the SwiftUI bindings with `swift run bindgen` after every Xcode update. It reads the macOS and the iOS SDK, and records which platforms have each API from which version. Files under `Generated/` are committed and never edited by hand, and a test fails when they fall behind either SDK.
- Test with `swift test`. Run a program with `swift run dui run <file.swift>`, check one with `swift run dui check <file.swift>`, and draw one with `swift run dui render <file.swift> <image.png>`.
- Benchmark with `swift build -c release`, then `.build/release/dui bench <file.swift>`. `Benchmarks/README.md` lists the fixed programs and their baselines.

## Architecture

Source runs through five stages: parse, resolve, compile, run, bridge.

- **Parse:** use SwiftSyntax. It tolerates incomplete source and parses incrementally, which streaming depends on.
- **Resolve:** resolve every name, overload, implicit member such as `.blue`, generic and protocol extension statically, before anything runs. Runtime type checks are not a fallback for failed resolution, because wrong guesses produce wrong behavior with no error.
- **Compile:** lower resolved code to bytecode, then discard the syntax tree. It costs about five times the memory of a compact AST and is slow to execute directly.
- **Run:** use a bytecode VM with heap-allocated frames so execution can suspend and resume. `body` runs to completion synchronously. `.task`, async functions and event handlers run as coroutines that suspend at `await`.
- **Bridge:** generate calls into SwiftUI, Swift Charts and Foundation from `.swiftinterface` files. Hand-written bridges need a stated reason, because hand-maintained name tables drift from the SDK and hide gaps.

Make each stage a separate SwiftPM target with one-way dependencies. The VM and bridges do not depend on SwiftSyntax.

Generated bridge code is deterministic, comes from one regeneration command, and is never edited by hand.

The root of a generated program is `struct ContentView: View`, which must be creatable with no arguments.

## Language contract

- The dialect is real Swift. Every program the engine accepts also compiles with `swiftc` and behaves the same. Capability and brand APIs are declared in stub modules so this stays true.
- Reject what cannot be matched exactly. A program that runs with different semantics is worse than one that fails.
- Every unsupported syntax, API, modifier and argument produces a diagnostic. Nothing is skipped silently, and no switch over API names has a default that does nothing.
- When the resolver handles a syntax node, it reads or rejects every part of it, including modifiers, attributes, effects, generics and initial values. A part nobody reads is skipped silently.
- Diagnostics are read by agents. Each one is a typed value with the line, column, the unsupported item and, where one exists, a supported alternative, so tests can assert on them without matching strings.
- Validation reports success only for programs that will render as written.

## State and rendering

- Emit real SwiftUI views. Do not reimplement layout, diffing or controls.
- State follows SwiftUI's identity rules. The VM keeps each view's `@State` in a box keyed by its position in the tree, so a child's state survives a parent re-render, and is released when the view leaves the tree. The engine builds the whole tree at once, so it cannot wait for SwiftUI to hand it storage.
- Preserve structural identity across `if`, `switch` and `ForEach`, so state and animations behave as in compiled code.
- Support `@State`, `@Binding`, `@Observable`, `@Environment` and result builders. Generic views such as `struct Card<Content: View>: View` are supported by type erasure, by the owner's decision: a type parameter constrained only to `View`, in a view struct, a method, an `extension View` method or a `some View` parameter, becomes hidden content that the caller's closure or view expression builds when the generic view's `body` places it, each placement in its own view site, so `@State` inside the content lives where it is placed, as in SwiftUI. Content closures may take values, as in `(Item) -> Row`. A view struct may mix `View` type parameters with data type parameters, as in `struct CardList<Item: Identifiable, Row: View>: View`: it is checked once with archetypes for its data parameters and erased content for its `View` ones, and each call infers the data types from its arguments and uses a specialization for those types, made while bodies resolve, whose `View` parameters stay erased. Anything that depends on the concrete content type stays rejected: `Content.self`, members of the content, content in an array, optional or dictionary, explicit type arguments such as `Card<Text>` or `CardList<Fruit, Text>`, a data type given only by a closure, a mixed generic view created inside its own declaration, and `extension Card where ...` other than `where Content == EmptyView` with initializers only.
- Accepted differences of erased generic views. This is the one place where "reject what cannot be matched exactly" is relaxed, for erased `View` type parameters only; it relaxes nothing else. It relaxes state and timing, never validity: every program the engine accepts with erased views still compiles with `swiftc`, so each erased type parameter stays its own type, `Content` and `() -> Content` stay distinct, `@ViewBuilder` is honored only where it was written, and a view is wrapped into content only where `swiftc` would infer the type parameter. Each difference has a program: a `ViewModifier`'s `content` or an `extension View` method's `self` passed into a generic view that hides it, repeats it or places it in a branch keeps one state, because the engine builds it once where the modifier is applied, where SwiftUI resets or duplicates it (`Conformance/KnownDivergences/modifier-content-hidden-by-a-generic-view.swift`, a disabled live test). Content is built when it is placed, not when the generic view is created, so code with side effects in a content closure or view argument runs at placement, once per placement; SwiftUI runs `body` code when it decides, so this is not comparable either way, and rendered programs avoid it. A new difference found later is either rejected or added here with its program.
- A `GeometryReader`'s size is hidden state at its site, written by the bridge's real reader like a binding on a later run-loop turn, at most once per display frame (`geometryFlushInterval`), so a feedback loop through `onChange` animates like its `swiftc` build and never holds the main thread; it never runs program code during layout. A reader's content is first built once its site has a size, as `swiftc` first evaluates it with the real size, so `onAppear`, `task` and `onChange` in it never see a size of zero that SwiftUI never gave; the reader draws empty for that one turn. A snapshot, `dui render` and the harness draw until the sizes settle.
- The engine rebuilds the whole tree after every batch that runs program code. That matches SwiftUI only while every value a `body` reads is tracked, so a class without `@Observable` must stay unreachable from views; keep that rule when adding new ways to hold or reach objects.

## Capabilities and safety

Treat every program as untrusted, since model output can be shaped by prompt injection from content the agent read.

- Programs reach the system only through capabilities the host grants. They have no file, process or dynamic-loading access. They can read the current time, and the host's time zone and locale through date formatting, never as a name such as `TimeZone.current.identifier`, and nothing else about the host.
- Capabilities are async Swift APIs with narrow surfaces, for example `try await Location.current()`, instead of raw frameworks and delegate classes.
- The host owns permission prompts and secrets. Secrets never enter interpreted code, so `SecureField` is excluded until secure entry is a host capability.
- Grants are per program, and network grants are limited to an allowlist of domains, because location and network together can exfiltrate data.
- Every capability follows the pattern in `Docs/Architecture.md` (Capabilities): its surface lives in the one `Capabilities` stub module, the resolver's table of it is checked against the stub by a test, the host implements a provider protocol and grants it through `CapabilityAccess`, which grants nothing by default, a refused call throws the capability's own error and gives the host a typed `CapabilityRefusal`, and the conformance harness runs both builds from one fixture in `Conformance/capability-fixtures.json`. Engine targets never link the system framework behind a capability, such as CoreLocation, and a test enforces it as for AppKit.
- Networking: the default `NetworkPolicy` grants nothing. The engine checks every request and every redirect against the policy in host code before any transport sees it: `https` only, the URL's parsed host (lowercased, trailing dot removed, ASCII only) equal to an allowed host or below a `*.` entry, no userinfo, no address literal or `localhost` unless listed exactly, no header the host owns such as `Cookie` or `Host`. Each program gets its own ephemeral `URLSession` with no cookies, credentials, cache or proxy, and limits on response size, body size, time, concurrency and requests per minute. A refused request throws `URLError(.cannotConnectToHost)` in the program and gives the host a typed `NetworkRefusal`. Tests use a stub `NetworkTransport` and never reach the internet.
- Enforce limits on steps, call depth and memory. No input may crash the host or hang the main thread.
- On macOS, nothing a program does reaches the host window. This rule is macOS's: on iOS, by the owner's decision, the engine draws SwiftUI's native `NavigationStack`, `NavigationSplitView`, toolbar, search field, sheets, full screen covers, alerts, confirmation dialogs and popovers, behind `#if os(iOS)`, and `ProgramView(chrome: .contained)` keeps the engine-drawn ones there instead. A native sheet or cover covers the whole host window, and a native bar is the host's own chrome, so an iOS host that shows a program beside its own UI must treat everything a program presents as untrusted: a program can draw a sheet that imitates the host, and nothing can prevent that. Such a host should pass `.contained`. On iOS a program may start at most 16 presentations within 4 seconds, and stops with `tooManyPresentations` past that. On macOS a real `NavigationStack` puts its back button, title, toolbar and search field into the hosting window, so the native navigation APIs stay out of the generated bindings, and the engine draws a contained stack with its own bar inside the program's bounds. Everything a program can observe, and everything outside the bar, still matches `swiftc`. Sheets, alerts, confirmation dialogs and popovers are window-modal on macOS, so they stay out of the bindings too, and the engine draws them as cards over a dimmed layer inside the program's bounds. Navigation stacks, tab views, pickers and presentations nest at most 12 deep, because nested AppKit-backed containers lay out slowly. `ContentUnavailableView` nests at most 4 deep on macOS, counted when the view tree is read, because nested ones lay out in exponential time there.
- Paths reachable from program input do not use force unwraps, `try!` or `fatalError`. Malformed programs surface as diagnostics.
- A custom `Shape`'s `path(in:)` runs synchronously in the VM while SwiftUI lays out, outside the program's batches: it parks any paused run, runs under its own step budget, and the bridge caches its result per shape value and rect. Keep it pure: the resolver rejects a `path(in:)` that prints, reads a mutable global or view state, awaits, or reaches a library call with side effects, and a new library call with a side effect joins that check. Never let it write program state or re-enter `ProgramModel`.
- Programs cannot reach the host app's resources, as a `swiftc` build of the program alone has none. Every key, asset and image name a program writes is looked up in an empty bundle, `programResourceBundle`: titles without a bundle parameter go through SwiftUI's label forms with `Text(key, bundle:)`, which is how SwiftUI builds them, bundle parameters get that bundle, and image names become an `ImageResource` in it. The engine's own titles, such as an alert card's OK and Cancel, come from the system frameworks' string tables, never the host's. `Font.custom` is rejected, because a font the host registered changes text width, and `String(localized:)`, `NSLocalizedString` and `Bundle` stay rejected. A new API that names a key, an asset or a font follows the same rule; a generator test fails when a generated call reaches the host bundle, and `HostResourceTests` runs `dui` inside an app bundle holding a translation, a named color and a named image and checks that a program draws, lays out and appears the same as without them. A program that reads layout, through `GeometryReader` or through which lazy rows appear, still learns the size its host gives it, the system's font metrics and Dynamic Type size, and the user's locale through the width of formatted values. Those describe the device and the user's settings, not the host app, a web page can measure the same, and the program can send them only to the hosts its grant allows, so layout readers need no network check.
- Interpreted views cannot open URLs. `Link` is drawn as SwiftUI draws it, and `SandboxedContent` discards every `openURL` action, including a `Link`'s tap and Markdown links in `Text`, and hands the URL to the host through `ProgramView(openURL:)`; `ProgramModel.openURLRequests` records it either way, like a network refusal. The engine never opens a URL itself, and `@Environment(\.openURL)` stays rejected until it follows the same path.
- `@AppStorage` reads and writes a per-program store, never the host app's `UserDefaults`: by default the values live as long as the session, and a host may pass `ProgramSession(settings:)` a store scoped to the program. `UserDefaults` itself stays rejected.
- Apple's frameworks can crash on bad values, so generated APIs are not trusted. Every callable API with a number parameter is run with extreme values in a conformance test, computed numeric view arguments beyond ±1e9 trap in the VM, literals beyond it are rejected (except a literal `.infinity` for `frame`'s `maxWidth` and `maxHeight`, which SwiftUI documents), and an API that still crashes joins the generator's safety list. Values that are not numbers can crash too: when the engine passed a hierarchical style to `.tint`, an overload Swift never picks for that spelling, SwiftUI recursed until the stack overflowed. A new kind of value gets a rendered program that applies it through each API that takes it, including controls. A new container view gets a deeply nested case in the extreme view test, because containers backed by AppKit controls can take exponential time to lay out: `TabView` took 7 seconds nested 20 deep.

## Performance

Performance is a primary design constraint. Measure in release builds on the benchmark suite. Targets below are for a 500-line program on an M1 Pro.

- Parse, resolve and compile finish within 10 ms.
- The main thread never stalls longer than 16 ms, including during network calls and streaming. Awaiting work suspends a coroutine and never blocks a thread.
- Each streamed chunk is processed within one 16 ms frame, using incremental parsing.
- VM hot paths avoid existentials, `Any` and per-instruction allocation, because type erasure and indirection dominate interpreter overhead.
- A performance claim in a commit or report includes its benchmark result.
- `swift test` times real clicks and typing in the UI benchmarks against `swiftc` builds of the same programs, and fails on a large slowdown or a main-thread stall over its cap. It times debug builds, so it catches large regressions only; release numbers come from `dui bench`. Most of a UI update's time is in SwiftUI and the bridge, which the engine benchmarks do not see.

## Streaming

Compile at declaration granularity, so a completed declaration can render before the rest of the source arrives.

## Concurrency

Generated programs are single-threaded, and all their code runs on the main actor. A `Machine` never crosses threads, because its reference counts are non-atomic.

- Support `async`/`await`, `try`, `.task` with cancellation, `Task { }` and `Task.sleep`. SwiftUI needs these.
- `await` suspends a coroutine and the host does the real work on its own threads. Programs never block a thread.
- Long-running programs stay responsive by running in step-quantum slices, not on other threads.
- Do not implement `actor`, `nonisolated`, `TaskGroup` or `DispatchQueue`. They get a diagnostic.
- Heavy or parallel work belongs in a host capability written in native Swift, for example `try await Receipt.scan(photo)`.
- Accept only async code Swift runs on the main actor: methods of views and `@MainActor` functions. An async function Swift would run on another executor is rejected, because its timing could differ from the engine's.
- A task sleeps on a clock the host supplies, never on a blocked thread. Engine tests use `ManualClock` and advance it by hand; conformance programs keep sleeps short and print only what does not depend on timing, and the interactive harness waits until no task is alive.
- A timer ticks on that same clock: the session schedules each tick as one wake and runs it as a batch, never through a run-loop timer, and a program that uses a timer is tested on `ManualClock` and in a live window, not by the comparison harness, which refuses it as it refuses reading the clock.

## Design systems

Generated code is brand-neutral and uses semantic values such as `.font(.title2)` and `.tint`, so any app can be rebranded without regenerating it. Bridges resolve fonts, colors and chart palettes through a token lookup from the start, because SwiftUI environment styling does not reach explicit text styles or Swift Charts series colors.

## Testing

- Differential tests are the definition of correct. Each conformance program is compiled with `swiftc` and run by the interpreter, then their output and rendered images are compared.
- New language or API support starts with a failing conformance program.
- A feature is done when its conformance programs pass and every unsupported variant has a test for its diagnostic.
- Conformance programs print only results Swift defines: sets and dictionaries iterate in an order Swift leaves undefined, so print sorted elements, counts or membership, and print `JSONEncoder` output only with `.sortedKeys`, and the clock changes between runs, so use fixed dates such as `Date(timeIntervalSince1970: 1_700_000_000)` and cover the clock with live engine tests. The harness refuses rendered and interactive programs that read the clock.
- Check behavior against `swiftc` through this suite. To compare a program, add it to the matching folder under `Conformance/` and run `swift test`, instead of running `swiftc` by hand in a script or an agent. The harness compiles, runs, caches and compares deterministically, and the check stays in the repo.
- Every bug fix adds a conformance program or engine test that fails without the fix. If the behavior cannot be tested, try to make it testable, and otherwise name the exception in the report to the user.
- Report the commands run and their results.

## Gotchas

- Tests must not overload the machine. Snapshots share one offscreen window, because creating a window for each draw goes through `WindowServer`, and thousands of them froze the whole display. Only a `LiveSnapshot` gets its own window, one per interactive program or timed UI run, ordered front off screen so real clicks and key events reach SwiftUI. The sweep has a budget of 15,000 draws, and values are sampled, not exhausted. Chart content gets two draws per number, inside a `Chart`, instead of the nine a view gets. Keep it counting real draws.
- A large array or dictionary literal in generated Swift is checked as one expression. The API table, as one literal of 920 entries, took the compiler 187 seconds and 58 GB of memory on every change to `EngineResolve`, and two builds at once filled the disk with swap. The generator writes it as functions of `append` statements. If a build takes minutes or a compiler process grows past a few GB, find the file and fix it. Never run two builds or test runs at once on this machine.
- The conformance tests keep each `swiftc`-built program's result beside its binary in `.build/conformance-cache`, and skip the extreme-value sweep when `EngineSwiftUI`, `EngineVM`, `EngineBytecode`, `BindingGenerator` and the test file are unchanged since it last passed; `DUI_FULL_SWEEP=1` forces it. `DUI_ONLY=name,other` runs only the conformance programs whose path contains a name. Engine test suites that run on the main actor go inside `OneAtATimeOnTheMainActor`, because a suite running beside `MainThreadTests` makes its main-thread gap measurements fail.
- Force a light appearance and an opaque background in rendered test snapshots. In dark mode, primary text is white and disappears on a transparent background, which looks like a rendering failure.
- With the frameworks, a clean release build takes seconds. Building from source takes about three minutes.
- SwiftPM's prebuilt SwiftSyntax applies only to macro targets, so it does not help engine targets. Do not link the toolchain's `lib/swift/host` libraries, because they are absent on machines without Xcode.
- The framework script relies on `swift build --build-system native`, which SwiftPM has deprecated. Expect to port it when that option is removed.
- Debug-build timings are not benchmark data.
- SwiftUI decides when and how often `body` and view closures run, so side effects there are not comparable with `swiftc`. `print` in `Menu`, `GroupBox` and `contextMenu` closures gives different output. Nothing rejects this yet, and rendered programs avoid it.
- The bridge's `renderView` calls itself once per modifier, so its stack frame times the modifier limit must fit the main thread's stack. The generator puts each API in its own non-inlined function for this reason. With every case inline, the frame reached about 60 KB, and 127 modifiers overflowed the stack and crashed the host.
- Keep rarely used work out of the `run` dispatch loop, in non-inlined functions. A larger `makeView` inside the loop slowed the VM by about 10%.
- Small edits to `Machine.swift` can change VM speed by about 20% for reasons not yet understood, even removing an unused parameter. Run the VM benchmark after every change to that file. `Sources/EngineVM/README.md` lists the known cases.
- `ChildViews` lays out children in a `ForEach` over their indexes, which gives every child an implicit `Int` tag. A hand-written container that matches tags uses its own tag type, `EngineTag`, or rows the program never tagged look tagged: a radio-group `Picker` drew them enabled where SwiftUI draws them disabled.
- Do not wrap bridged children in `EquatableView` or `.equatable()`. It hides their structure from the container, so `Grid` rows and empty children laid out differently from `swiftc`. `NodeView` already compares equal cheaply when `ProgramModel` shares unchanged subtrees.
- `ViewSnapshot.swift` is compiled into every `swiftc` test build, so it cannot import engine targets. Code that drives a live engine program belongs in `EngineHarness`.
- A trapping Swift program loses buffered `print` output when stdout is not a terminal. The conformance harness turns buffering off, so compare trap output through it and not through shell redirection.
- SwiftSyntax computes node positions by recursing down first children, and postfix chains do not count toward the parser's nesting limit. Keep the depth check in `EngineParse`, or a long chain overflows the host stack.

## Conventions

- `Docs/Architecture.md` is the overview, and each target has a `README.md` with a diagram. Update them in the same commit when a target's responsibilities, limits or files change. A new target gets a README, excluded from the target in `Package.swift`.
- Commit each meaningful piece of work as it lands, so the history stays easy to follow.
- Follow the `coding-round` skill in `.claude/skills/coding-round` for every round of code changes. Its review runs in a read-only sub-agent that reports suspected divergences as programs. The author adds them to the matching folder under `Conformance/` and runs `swift test`.
- Do not write comments in code. Make intent clear through naming, small functions and structure. Leave existing comments alone unless a change makes them wrong.
- Existing interpreters such as Kiln and SwiftScript, and Bitrig's writeups, are reference material, not dependencies.
- Keep project rules in this file and workflow steps in the `coding-round` skill. `CLAUDE.md` only imports this file, because Claude Code does not load `AGENTS.md` by itself. Keep it to that one line.
