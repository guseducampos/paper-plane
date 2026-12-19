<div align="center">

<img src="assets/icon.png" width="96" height="96" alt="Paper Plane icon">

# Paper Plane

**Run agent-generated Swift & SwiftUI inside your macOS or iOS app — natively, sandboxed, and with zero compile step.**

Swift 6.4 · macOS 26+ & iOS 26+ · Apache-2.0 · Pre-release

[Showcase](#showcase) · [What You Can Build](#what-you-can-build) · [Benchmarks](#benchmarks) · [How It Works](#how-it-works) · [Using the Interpreter](#using-the-interpreter) · [Design-System Packages](#design-system-packages) · [CLI (`paperplane`)](#cli-paperplane) · [Docs](#documentation)

</div>

---

Paper Plane is an in-process Swift and SwiftUI interpreter written in Swift. It parses, statically resolves, and compiles Swift source into compact bytecode in a few milliseconds, executes it on a suspendable VM, and renders **real native SwiftUI views**.

Every program Paper Plane accepts also compiles with `swiftc` and behaves the same. Unsupported syntax or APIs fail statically with structured, agent-readable diagnostics instead of silently misbehaving.

## Showcase

All of the apps below are **plain SwiftUI source files interpreted live inside `PaperPlaneShowcase` on macOS** — with GPU Metal shaders, `Canvas`, Swift Charts, multi-file protocols, inline AI chat cards, and host-controlled sandbox capabilities:

<table>
  <tr>
    <td align="center" width="50%">
      <img src="assets/showcase/metal-3d-worlds.png" alt="3D Metal Worlds running in PaperPlaneShowcase on macOS"><br>
      <sub><b>3D Metal Worlds</b> — live GPU raymarched black hole via <code>MetalShaderView</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/showcase/seven-speed-bike.png" alt="7-Speed Bike inline chat card in PaperPlaneShowcase on macOS"><br>
      <sub><b>7-Speed Bike (Exploded View)</b> — interactive <code>Canvas</code> &amp; gear sim inline in a chat thread</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="assets/showcase/ai-chat-card.png" alt="AI Chat Inline Card in PaperPlaneShowcase on macOS"><br>
      <sub><b>AI Chat Inline Card</b> — <code>HostData</code>, <code>Host</code> actions, Swift Charts &amp; <code>.inlineCard</code></sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/showcase/quant-workbench.png" alt="Quant Options Workbench in PaperPlaneShowcase on macOS"><br>
      <sub><b>Quant Options Workbench</b> — 3-file Black-Scholes, Monte Carlo Charts &amp; Canvas scrubber</sub>
    </td>
  </tr>
</table>

<details>
<summary><b>iOS screenshots (iPhone Simulator)</b></summary>
<br>
<table>
  <tr>
    <td align="center" width="33%">
      <img src="Examples/screenshots/ios/weather.png" alt="Weather on iOS" width="240"><br>
      <sub><b>Weather (iOS)</b></sub>
    </td>
    <td align="center" width="33%">
      <img src="Examples/screenshots/ios/food-truck.png" alt="Food Truck on iOS" width="240"><br>
      <sub><b>Food Truck (iOS)</b></sub>
    </td>
    <td align="center" width="33%">
      <img src="Examples/screenshots/ios/expenses.png" alt="Expenses on iOS" width="240"><br>
      <sub><b>Expenses (iOS)</b></sub>
    </td>
  </tr>
</table>
</details>

### Launch the Showcase App (`PaperPlaneShowcase`)

Want to click through **27 live interpreted apps** — including **3D Metal Worlds** (raymarched black hole, 3D Mandelbulb, alpine ocean), **Metal Shader Studio**, **N-Body Orbit Sandbox**, **Graph & Pathfinding Studio**, **Quant Options Workbench**, **Intelligent UI (GPT-6)** demos, a live **Streaming Compiler** demo, inline AI chat cards, a **10,000-row lazy list**, and a live source editor with streaming replay?

```sh
# macOS
swift run PaperPlaneShowcase

# iOS Simulator
Scripts/run-showcase-ios.sh
```

*(If you've built the local SwiftSyntax frameworks, prefix with `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1`.)* See [Sources/PaperPlaneShowcase/PaperPlaneShowcase.md](Sources/PaperPlaneShowcase/PaperPlaneShowcase.md) for the full catalog.

## What You Can Build

Paper Plane is an **embeddable Swift package** — an engine you import into your own macOS or iOS app, not a standalone app builder. Once it's inside your app, your app can render real native SwiftUI from source code it has never seen before:

- **AI chats that reply with real UI, not walls of text.** If you're building an AI assistant for macOS or iOS, *"compare Kyoto flights"* or *"split this dinner bill"* doesn't have to return a Markdown table or a WebView. Stream SwiftUI straight from your model (`StreamingCompiler`) and mount a native interactive card right inside the message bubble (`.inlineCard`) — complete with sliders, Swift Charts, and buttons that talk back to your app (`Host.sendPrompt`, `Host.emit`).
- **Throwaway micro-apps on the fly.** Build a workspace or companion app where users conjure small, single-purpose native tools for whatever they're doing right now — a Sunday roast timer, an apartment comparison sheet, a study quiz, a compound-savings slider — use them natively, and fold them away like a paper plane when the moment passes.
- **Live SwiftUI canvases inside coding agents and dev tools.** Building a Mac code editor, an AI coding agent, or a UI design tool? Embed Paper Plane to preview SwiftUI edits in ~3 ms without invoking `swiftc` or waiting on Xcode Previews — and load a `.paperplane` package so the preview uses a team's actual components, colors, strings, and images.
- **Visual explainers, calculators, and GPU toys generated at runtime.** Let your app turn a question, a dataset, or an allowlisted API response into something people can actually touch: an exploded mechanical diagram on `Canvas`, a draggable options payoff curve, a 10,000-row searchable feed, or a live Apple Silicon `MetalShaderView`.
- **Sandboxed extensions and dynamic screens.** Power user-authored inspector panels, custom widgets, or dynamic screens written in real SwiftUI using your app's own design system — safely contained inside your window with zero network, location, or host access unless you grant it.

> [!NOTE]
> **iOS App Store distribution:** Apple currently prohibits iOS apps distributed on the App Store from downloading and executing interpreted code outside WebKit/JavaScriptCore (App Store Review Guidelines §2.5.2). Today, Paper Plane is best suited for **macOS apps distributed outside the Mac App Store**, **internal/enterprise iOS apps**, and **local or developer-built tools**.

Curious what interpreted single-file apps look like? Browse 11 standalone examples — Weather, Hacker News, Mastodon Timeline, Expenses, Reminders, Food Truck, and more — in [Examples/Examples.md](Examples/Examples.md).

## What Paper Plane Supports

- **Real Swift & SwiftUI**: `@State`, `@Binding`, `@Observable`, `@Environment`, `@ViewBuilder`, generics, protocols, `ViewModifier`, `async`/`await`, `.task`, timers, Swift Charts, `Canvas`, `DragGesture`, `SpatialTapGesture`, `MetalShaderView`, and on-demand lazy 10,000-row lists.
- **Fast, zero-compile execution**: compiles 500 lines to bytecode in **~3.2 ms** and builds a 2,048-button view tree in **~1.5 ms** on Apple Silicon ([Benchmarks](Benchmarks/Benchmarks.md)). Includes `StreamingCompiler` for progressive, declaration-by-declaration rendering as an LLM streams code.
- **Sandboxed by default**: programs start with **zero** network, location, or host access. Hosts explicitly grant allowlisted `NetworkPolicy` domains, `LocationProvider`, `HostDataProvider`, and `HostProvider` actions. Execution runs under step, memory, task, timer, and presentation budgets, with contained navigation/sheets that cannot hijack your host window.
- **Design-system packages (`.paperplane`)**: import your existing SwiftPM design system without compiling it — preserving `public`/`internal` visibility and reading `.xcstrings`, `.lproj`, color sets (sRGB & Display P3, light/dark), and 1x/2x/3x image sets via `bundle: .module`.
- **Verified against `swiftc`**: a conformance suite compares interpreted programs pixel-for-pixel and interactively against real `swiftc` builds on macOS and iOS.

## Benchmarks

Paper Plane stays within **~1.1–1.2×** of compiled SwiftUI (`swiftc -O`) on startup and memory footprint while starting **2–4× faster** and using **3–13× less memory** than `WKWebView` (React 18) on Apple Silicon:

<p align="center">
  <img src="assets/benchmarks-comparison.png" alt="Paper Plane vs. Compiled SwiftUI, AppKit & Web benchmark comparison on Apple M1 Pro" width="100%">
</p>

See [Benchmarks/Benchmarks.md](Benchmarks/Benchmarks.md) for full methodology, vanilla JS & Time Profiler breakdowns, and reproduction scripts (`Scripts/bench-suite.sh`, `Scripts/perf-baseline.sh`).

## How It Works

```mermaid
flowchart LR
    source["Swift / SwiftUI Source"] --> parse["EngineParse<br/>SwiftSyntax"]
    parse --> resolve["EngineResolve<br/>Static types, overloads & SDK rules"]
    resolve --> compile["EngineCompile<br/>Compact bytecode"]
    compile --> vm["EngineVM<br/>Heap frames & coroutines"]
    vm --> bridge["EngineSwiftUI<br/>Generated SDK bridge → Real SwiftUI"]
```

Each stage is a separate SwiftPM target with one-way dependencies. The VM and SwiftUI bridge do not depend on SwiftSyntax, and the syntax tree is discarded right after bytecode emission. See [Docs/Architecture.md](Docs/Architecture.md) for the full design.

## Using the Interpreter

Paper Plane ships two SwiftPM library products (both support **macOS 26+** and **iOS 26+**):

| Product | Use it for | Main entry points |
|---|---|---|
| [**`Engine`**](Sources/Engine/Engine.md) | Headless Swift execution, validation, diagnostics, streaming compilation | `runProgram`, `compileProgram`, `StreamingCompiler` |
| [**`PaperPlane`**](Sources/PaperPlane/PaperPlane.md) | Embedding live, interactive SwiftUI views in your app *(re-exports `Engine`)* | `compileProgram` → `ProgramSession` → `makeProgramModel()` → `ProgramView` |

### 1. Add the SwiftPM Dependency

Requires **Xcode 27 (Swift 6.4)**. SwiftSyntax is the only dependency.

```swift
// Package.swift
dependencies: [
    .package(url: "https://github.com/guseducampos/paper-plane.git", branch: "main"),
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [
            .product(name: "PaperPlane", package: "paper-plane"), // or "Engine" for headless use
        ]
    ),
]
```

*(For a local checkout on disk, use `.package(name: "PaperPlane", path: "../paper-plane")` and `package: "PaperPlane"`.)*

### 2. Run Headless Swift (`Engine`)

Use `Engine` when you want to validate source, inspect structured diagnostics, or execute Swift without any UI framework:

```swift
import Engine

let result = runProgram(source: """
let values = [2, 4, 6, 8]
print(values.reduce(0, +))
""")

switch result.outcome {
case .completed:
    print(result.output) // "20\n"
case .trapped(let trap):
    print("Runtime trap at \(trap.line):\(trap.column): \(trap.reason)")
case .rejected(let diagnostics):
    for d in diagnostics {
        print("\(d.line):\(d.column) [\(d.code.rawValue)] \(d.item)")
    }
}
```

### 3. Embed Live SwiftUI (`PaperPlane`)

A program rendered by `PaperPlane` defines `struct ContentView: View` (init with no arguments). Compile once, create a `ProgramSession` for the lifetime of the screen, call `makeProgramModel()` once, and render `ProgramView(model:)`:

```swift
import PaperPlane
import SwiftUI

struct InterpretedCardHost: View {
    @State private var session: ProgramSession?
    @State private var model: ProgramModel?
    @State private var errorText: String?

    let source: String

    var body: some View {
        Group {
            if let model {
                ProgramView(model: model, cardSizing: .inlineCard)
            } else if let errorText {
                Text(errorText).foregroundStyle(.red)
            }
        }
        .onAppear { mount() }
        .onDisappear { _ = session?.close() }
    }

    @MainActor
    private func mount() {
        switch compileProgram(source: source) {
        case .rejected(let diagnostics):
            errorText = diagnostics.map { "\($0.line):\($0.column): \($0.item)" }.joined(separator: "\n")
        case .compiled(let program):
            let session = ProgramSession(program, lazyRows: .onDemand, chrome: .contained)
            guard let model = session.makeProgramModel() else {
                _ = session.close()
                errorText = session.failure?.message ?? "Missing ContentView"
                return
            }
            self.session = session
            self.model = model
        }
    }
}
```

> **Lifecycle rule:** create `ProgramSession` once per screen, retain the session/model across SwiftUI updates, and call `session.close()` (or `await session.closeAfterTheBatch()`) when discarding or replacing the program.

### 4. Grant Network & Host Capabilities

By default, programs have no network, location, or host bridge access. Pass `network:` and `capabilities:` to `ProgramSession` only when you want to grant them:

```swift
let network = NetworkAccess(
    policy: NetworkPolicy(allowedHosts: ["api.open-meteo.com"])
)
let capabilities = CapabilityAccess(
    hostData: .granted(FixedHostDataProvider(strings: ["userName": "Ada"])),
    host: .granted(myHostProvider)
)

let session = ProgramSession(
    program,
    network: network,
    capabilities: capabilities,
    lazyRows: .onDemand,
    chrome: .contained
)
```

### 5. Stream LLM-Generated Code (`StreamingCompiler`)

When an agent streams SwiftUI token-by-token, feed chunks to `StreamingCompiler`. It skips mid-declaration re-parses and emits `.ready(CompiledProgram, StreamingProgress)` as soon as a complete `ContentView` arrives:

```swift
let compiler = StreamingCompiler()

for await chunk in tokenStream {
    if case .ready(let program, _) = compiler.append(chunk) {
        mount(program)
    }
}

if case .compiled(let finalProgram) = compiler.finish() {
    mount(finalProgram)
}
```

### 6. Try the Standalone Integration Examples

[Integration/Standalone](Integration/Standalone/Package.swift) consumes this repo the exact way an external host app does, with zero setup:

```sh
swift run --package-path Integration/Standalone Headless
swift run --package-path Integration/Standalone ViewHost
```

- [`Headless`](Integration/Standalone/Sources/Headless/main.swift) runs Swift without linking any UI framework and verifies a rejected diagnostic.
- [`ViewHost`](Integration/Standalone/Sources/ViewHost/main.swift) renders an interactive SwiftUI counter offscreen, triggers its button twice, verifies pixel changes, and confirms zero leaked program memory on `close()`.

## Design-System Packages

Let generated programs `import MyDesignSystem` and use your team's real SwiftUI components, colors, images, and localized strings — without compiling the package at runtime.

1. **Bundle your SwiftPM package** into a `.paperplane` folder:
   ```sh
   swift run paperplane add --spm path/to/MyDesignSystem --output .
   ```
   `paperplane add` reads `Package.swift` via `swift package dump-package`, copies each library target's Swift sources and processed resources (`.xcassets`, `.xcstrings`, `.lproj`), and compile-checks the result before writing `MyDesignSystem.paperplane`.

2. **Load it in your host app** (macOS & iOS):
   ```swift
   let designSystem = try DesignSystemPackage(contentsOf: packageURL)
   let result = compileProgram(source: generatedSource, packages: [designSystem])
   ```

3. **Or run it from the CLI**:
   ```sh
   swift run paperplane run program.swift --package MyDesignSystem.paperplane
   swift run paperplane render program.swift out.png --package MyDesignSystem.paperplane --live
   ```

## CLI (`paperplane`)

The `paperplane` tool lets you validate, run, render, benchmark, and package programs from the terminal:

```sh
# Validate a program (macOS or iOS target)
swift run paperplane check Examples/timeline.swift
swift run paperplane check Examples/ios/timeline.swift --platform ios

# Run a program and print its stdout
swift run paperplane run program.swift

# Render a SwiftUI view to PNG
swift run paperplane render Examples/timeline.swift .build/timeline.png --live

# See structured diagnostics on unsupported Swift
swift run paperplane check Conformance/Rejected/actor-declaration.swift

# Run release benchmarks
swift build -c release
.build/release/paperplane bench Benchmarks/compile-500-lines.swift
```

See [Sources/PaperPlaneCLI/PaperPlaneCLI.md](Sources/PaperPlaneCLI/PaperPlaneCLI.md) for all flags (`--include`, `--module`, `--package`, `--location`, `--allow-host`, `--size`).

## Development & Testing

Check that Xcode 27 / Swift 6.4 is active (`swift --version`; if not, point `DEVELOPER_DIR` at Xcode 27's `Contents/Developer`).

- **Fast builds & `swift test`:** SwiftSyntax built from source in debug mode is unoptimized and will trip compile-time caps in `swift test`. Build the prebuilt xcframeworks once (~9 min), then set the env var:
  ```sh
  Scripts/build-swiftsyntax-frameworks.sh
  export PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1
  swift test
  ```
- **Standalone consumer check** (verifies public API & zero-setup source build):
  ```sh
  Scripts/check-standalone.sh
  ```
- **iOS simulator checks:**
  ```sh
  Scripts/run-ios.sh [--package MyDesignSystem.paperplane] path/to/program.swift
  Scripts/test-ios.sh accepted   # also: sample, extreme, bench, resources, compare
  ```

## Documentation

| Guide | What's inside |
|---|---|
| [Docs/Architecture.md](Docs/Architecture.md) | 5-stage pipeline, bytecode VM, state identity, capabilities & safety |
| [Sources/Engine/Engine.md](Sources/Engine/Engine.md) | Full `Engine` API, networking, capabilities, streaming & `.paperplane` |
| [Sources/PaperPlane/PaperPlane.md](Sources/PaperPlane/PaperPlane.md) | Embedding `ProgramView`, session lifecycle & `ProgramChrome` |
| [Sources/PaperPlaneShowcase/PaperPlaneShowcase.md](Sources/PaperPlaneShowcase/PaperPlaneShowcase.md) | 27-demo showcase app for macOS and iOS |
| [Sources/PaperPlaneCLI/PaperPlaneCLI.md](Sources/PaperPlaneCLI/PaperPlaneCLI.md) | Complete CLI reference & `paperplane add --spm` rules |
| [Examples/Examples.md](Examples/Examples.md) | Full example apps and screenshots |
| [Benchmarks/Benchmarks.md](Benchmarks/Benchmarks.md) | Release benchmarks and Apple Silicon baselines |
| [Development](Docs/Development.md) | SwiftSyntax setup, SDK updates, testing and simulator commands |
| [Accepted rendering differences](Docs/AcceptedDivergences.md) | Approved exceptions and the programs that demonstrate them |
| [Docs/Pending.md](Docs/Pending.md) | Known gaps, rejected features, and open items |
| [SECURITY.md](SECURITY.md) | Security model, sandbox limits & vulnerability reporting |

## Known Limits & Pre-Release Status

Paper Plane is pre-release (no tagged versions yet; APIs can change between commits). Every program the engine accepts compiles with `swiftc`, with a small set of explicitly documented state/timing differences in [Accepted rendering differences](Docs/AcceptedDivergences.md). See [Pending](Docs/Pending.md) for open issues and [KnownDivergences](Conformance/KnownDivergences) for reproducing programs.

## Issues & Contributions

Open an issue with the program source, platform, and expected behavior. Pull requests are not reviewed yet. Report security vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## License

Paper Plane is available under the [Apache License 2.0](LICENSE).
