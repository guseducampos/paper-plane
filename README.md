<div align="center">

<img src="assets/icon.png" width="96" height="96" alt="Paper Plane icon">

# Paper Plane

**Embeddable Swift & SwiftUI interpreter for macOS and iOS — native SwiftUI rendering, sandboxed execution, without invoking `swiftc`.**

Swift 6.4 · macOS 26+ & iOS 26+ · Apache-2.0 · Pre-release

[Showcase](#showcase) · [Benchmarks](#benchmarks) · [Capabilities](#capabilities) · [How It Works](#how-it-works) · [Quick Start](#quick-start) · [Guides](#guides)

</div>

---

Paper Plane is an embeddable Swift package for macOS and iOS. It parses, statically resolves, and compiles a [subset of Swift](Docs/SupportedSwift.md) to bytecode inside your app in milliseconds, runs it on a suspendable VM, and renders **real native SwiftUI views** without invoking `swiftc` on the supplied source.

Use **Engine** to validate or run programs without a UI. Use **PaperPlane** to embed interactive SwiftUI views inside your app.

## Showcase

Every screen below is a plain SwiftUI source file interpreted live inside `PaperPlaneShowcase` — using GPU Metal shaders, `Canvas`, Swift Charts, multi-file modules, inline chat cards, and host-granted capabilities:

<table>
  <tr>
    <td align="center" width="50%">
      <img src="assets/showcase/metal-3d-worlds.png" alt="3D Metal Worlds running in PaperPlaneShowcase on macOS"><br>
      <sub><b>3D Metal Worlds</b> — live GPU raymarched black hole via <code>MetalShaderView</code> (<a href="Sources/PaperPlaneShowcase/Metal3DWorldsDemo.swift">source</a>)</sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/showcase/seven-speed-bike.png" alt="7-Speed Bike inline chat card in PaperPlaneShowcase on macOS"><br>
      <sub><b>7-Speed Bike</b> — interactive <code>Canvas</code>, gear simulation &amp; explode slider inline in a chat thread (<a href="Examples/seven-speed-bike.swift">source</a>)</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="assets/showcase/ai-chat-card.png" alt="AI Chat Inline Card in PaperPlaneShowcase on macOS"><br>
      <sub><b>AI Chat Inline Card</b> — <code>HostData</code>, <code>Host</code> actions, Swift Charts &amp; <code>.inlineCard</code> (<a href="Sources/PaperPlaneShowcase/ShowcaseDemos.swift">source</a>)</sub>
    </td>
    <td align="center" width="50%">
      <img src="assets/showcase/quant-workbench.png" alt="Quant Options Workbench in PaperPlaneShowcase on macOS"><br>
      <sub><b>Quant Options Workbench</b> — 3-file Black-Scholes, Monte Carlo Charts &amp; <code>Canvas</code> scrubber (<a href="Sources/PaperPlaneShowcase/EngineChallengeDemos.swift">source</a>)</sub>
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
      <sub><b>Weather (iOS)</b> — <a href="Examples/ios/weather.swift">source</a></sub>
    </td>
    <td align="center" width="33%">
      <img src="Examples/screenshots/ios/food-truck.png" alt="Food Truck on iOS" width="240"><br>
      <sub><b>Food Truck (iOS)</b> — <a href="Examples/ios/food-truck.swift">source</a></sub>
    </td>
    <td align="center" width="33%">
      <img src="Examples/screenshots/ios/expenses.png" alt="Expenses on iOS" width="240"><br>
      <sub><b>Expenses (iOS)</b> — <a href="Examples/ios/expenses.swift">source</a></sub>
    </td>
  </tr>
</table>
</details>

Launch the [demo host](Sources/PaperPlaneShowcase/PaperPlaneShowcase.md) to inspect live source, test streaming replay, and try the standalone apps (see [Examples and screenshots](Examples/Examples.md) for all 11 macOS and iOS programs):

```sh
swift run PaperPlaneShowcase      # macOS
Scripts/run-showcase-ios.sh       # iOS Simulator
```

## Benchmarks

On the charted macOS workloads (Apple M1 Pro, release builds, median of 7 runs), Paper Plane stays within **1.09–1.22×** of compiled SwiftUI (`swiftc -O`) on peak memory footprint and **1.17–1.47×** on cold startup, while starting **2.0–4.2× faster** and using **3.1–13.3× less memory** than `WKWebView` (React 18):

<p align="center">
  <img src="assets/benchmarks-comparison.png" alt="Paper Plane vs. Compiled SwiftUI, AppKit and Web benchmark comparison on Apple M1 Pro" width="100%">
</p>

| Workload (Apple M1 Pro, release) | Compile | View / Rebuild | First Frame / Press / Stall |
|---|---:|---:|---:|
| [`compile-500-lines.swift`](Benchmarks/compile-500-lines.swift) — parse, resolve & emit 500 lines | **3.20 ms** | — | — |
| [`ui-settings-form.swift`](Benchmarks/ui-settings-form.swift) — 40-row form with toggles & fields | **1.18 ms** | **0.13 / 0.12 ms** | 9.19 / 11.1 / 9.51 ms |
| [`ui-dashboard.swift`](Benchmarks/ui-dashboard.swift) — stat cards, Swift Chart, 120-row search | **1.89 ms** | **0.40 / 0.45 ms** | 23.6 / 19.9 / 20.6 ms |
| [`ui-lazy-simple-rows-10000.swift`](Benchmarks/ui-lazy-simple-rows-10000.swift) — 10,000 lazy `LazyVStack` rows | **0.35 ms** | **0.01 / 0.003 ms** | **3.59 / 7.07 / 3.21 ms** |
| [`view-tree.swift`](Benchmarks/view-tree.swift) — 2,048-button stress tree | **0.35 ms** | **1.54 / 1.63 ms** | 495.9 / 128.2 / 104.5 ms |

Results vary by workload — for example, React reaches the first frame ahead of both Paper Plane and compiled SwiftUI on the non-virtualized 2,048-button stress test (`view-tree.swift`). See [Benchmarks/Benchmarks.md](Benchmarks/Benchmarks.md) for all workloads, vanilla JS and AppKit tables, methodology, and reproduction scripts (`Scripts/bench-suite.sh`, `Scripts/perf-baseline.sh`).

## Capabilities

- **Native Swift & SwiftUI** — `@State`, `@Binding`, `@Observable`, `@Environment`, `@ViewBuilder`, generics, protocols, `ViewModifier`, `async`/`await`, `.task`, timers, Swift Charts, `Canvas`, gestures, `MetalShaderView`, and on-demand lazy rows. See [Supported Swift and limitations](Docs/SupportedSwift.md).
- **Streaming compilation** — `StreamingCompiler` parses and compiles completed top-level declarations as source arrives so hosts can render progressive previews while an agent streams code. See [Stream source](Sources/Engine/Engine.md#stream-source).
- **Sandboxed by default** — programs start with no network, location, or host bridge access. Hosts explicitly grant allowlisted `NetworkPolicy` domains and capability providers (`Location`, `HostData`, `Host`). Execution enforces step, stack, memory, task, timer, and presentation budgets. When untrusted UI shares a window with host controls, pass `chrome: .contained` on iOS and clip with `cardSizing: .inlineCard`. See [host safeguards](SECURITY.md#embedding-untrusted-views).
- **Design-system packages (`.paperplane`)** — import self-contained SwiftPM component libraries and their processed assets (`.xcstrings`, `.lproj`, color sets, image sets) via `bundle: .module`. See [Import a design system](Sources/PaperPlaneCLI/PaperPlaneCLI.md#import-a-design-system).
- **Differential conformance testing** — selected programs are compared against `swiftc` builds on macOS and iOS for output, rendered pixels, and interactive flows. Known compatibility gaps and approved differences are tracked in [Supported Swift and limitations](Docs/SupportedSwift.md#compatibility-with-swift).

> [!NOTE]
> **Distribution:** If your app downloads or executes generated code, review Apple's [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), particularly sections 2.5.2 and 4.7. See [distribution guidance](Docs/SupportedSwift.md#distribution).

## How It Works

```mermaid
flowchart LR
    source["Swift / SwiftUI Source"] --> parse["EngineParse<br/>SwiftSyntax"]
    parse --> resolve["EngineResolve<br/>Static types, overloads & SDK rules"]
    resolve --> compile["EngineCompile<br/>Compact bytecode"]
    compile --> vm["EngineVM<br/>Heap frames & coroutines"]
    vm --> bridge["EngineSwiftUI<br/>Generated SDK bridge → Real SwiftUI"]
```

Each stage is a separate SwiftPM target with one-way dependencies. The syntax tree is discarded after bytecode emission, and neither the VM nor the SwiftUI bridge depends on SwiftSyntax. See [Docs/Architecture.md](Docs/Architecture.md).

## Quick Start

Paper Plane is in pre-release. APIs can change between commits. Requires **Xcode 27** and **Swift 6.4**. Host apps target **macOS 26+** or **iOS 26+**.

### Add the package

In Xcode, add `https://github.com/guseducampos/paper-plane.git` (`main` branch) and link the product you need. In `Package.swift`:

```swift
.package(url: "https://github.com/guseducampos/paper-plane.git", branch: "main")
```

| Task | Product dependency |
|---|---|
| Run Swift without a UI | `.product(name: "Engine", package: "paper-plane")` |
| Embed interactive SwiftUI *(re-exports `Engine`)* | `.product(name: "PaperPlane", package: "paper-plane")` |

### Run a program

Put this code in `main.swift` in a command-line target that depends on `Engine`:

```swift
import Engine

let result = runProgram(source: "print(6 * 7)")
switch result.outcome {
case .completed:
    print(result.output, terminator: "")
case .rejected(let diagnostics):
    for diagnostic in diagnostics {
        print("\(diagnostic.line):\(diagnostic.column): \(diagnostic.item)")
    }
case .trapped(let trap):
    print(trap.reason)
}
```

The program prints `42`. A rejection means compilation failed; a trap means execution stopped. Use [`compileProgram`](Sources/Engine/Engine.md#compile-a-program) to validate source without running it.

### Embed a view or try the standalone examples

Follow the [inline card example](Sources/PaperPlane/PaperPlane.md#embed-a-view) for a complete `InterpretedCard` view with session ownership, containment, and error handling.

From the repository root on macOS, run either [standalone example](Integration/Standalone/Package.swift):

```sh
swift run --package-path Integration/Standalone Headless
swift run --package-path Integration/Standalone ViewHost
```

`Headless` prints `42`. `ViewHost` clicks the counter twice offscreen, verifies the rendered pixels and error/recovery paths, and prints `Counter reached 2`.

## Guides

| Task | Start here |
|---|---|
| Check language support or diagnose a difference | [Supported Swift and limitations](Docs/SupportedSwift.md) |
| Browse all 11 example apps and screenshots | [Examples and screenshots](Examples/Examples.md) |
| Embed SwiftUI views and manage session lifecycles | [PaperPlane](Sources/PaperPlane/PaperPlane.md) |
| Stream source or grant network and capability access | [Engine](Sources/Engine/Engine.md) |
| Render PNGs, benchmark, or import a design system | [Command-line tools](Sources/PaperPlaneCLI/PaperPlaneCLI.md) |
| Understand the compiler, VM, and generated bridge | [Architecture](Docs/Architecture.md) |
| Inspect full benchmarks and reproduction scripts | [Benchmarks and methodology](Benchmarks/Benchmarks.md) |
| Review approved behavioral differences | [Accepted differences](Docs/AcceptedDivergences.md) |
| Build, test, and run iOS simulator checks | [Development](Docs/Development.md) |
| Review trust boundaries or report a vulnerability | [Security](SECURITY.md) |

## Reporting issues

Include the program, platform, expected behavior, and actual result. Report [security issues privately](SECURITY.md#how-to-report). The project is not reviewing pull requests yet.

[Apache License 2.0](LICENSE)
