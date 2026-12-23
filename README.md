<div align="center">

<img src="assets/icon.png" width="96" height="96" alt="Paper Plane icon">

# Paper Plane

**Embeddable Swift & SwiftUI interpreter for macOS and iOS — native SwiftUI rendering, sandboxed execution, without invoking `swiftc`.**

Swift 6.4 · macOS 26+ & iOS 26+ · Apache-2.0 · Pre-release

[Showcase](#showcase) · [Benchmarks](#benchmarks) · [Capabilities](#capabilities) · [How It Works](#how-it-works) · [Quick Start](#quick-start) · [Guides](#guides)

</div>

---

Paper Plane is an embeddable Swift package for macOS and iOS. It parses, statically resolves, and compiles a [subset of Swift](Docs/SupportedSwift.md) to bytecode inside your app in milliseconds, runs it on a suspendable VM, and renders **real native SwiftUI views** without invoking `swiftc` on the supplied source.

Use **Engine** to validate or run programs without a UI. Use **PaperPlane** to embed interactive SwiftUI views inside your app. Use **PaperPlaneAgent** to let a language model write those views and drive your app through typed, user-approved tools.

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
  <tr>
    <td align="center" colspan="2">
      <img src="assets/showcase/booking-agent.png" alt="Booking Agent card with the app's approval panel in PaperPlaneShowcase on macOS" width="60%"><br>
      <sub><b>Booking Agent</b> — a scripted model writes the card, the card searches and books through JSON tools, and the app asks before it books (<a href="Sources/PaperPlaneShowcase/BookingAgentDemo.swift">source</a>)</sub>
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
- **Typed tools for agents** — describe your app's data and actions in one JSON manifest. Generated cards call them with `Host.call`, get JSON back, and follow live values with `HostData.next`. The engine checks names while compiling and JSON in both directions, and asks your app before an action runs unless you say otherwise. See [Host manifest](Sources/Engine/Engine.md#host-manifest).
- **Agent loop** — `PaperPlaneAgent` works with any model that streams text. It teaches the model with a built-in skill and your manifest, streams the reply into a live card, sends compile errors back for repair, and reports the card's state and results on the next turn. See [PaperPlaneAgent](Sources/PaperPlaneAgent/PaperPlaneAgent.md).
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
| Let a language model write and drive the cards | `.product(name: "PaperPlaneAgent", package: "paper-plane")` |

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

### Let a model write and drive a card

Describe what your app offers once. `PaperPlaneAgent` turns it into instructions for the model, checks it when the card compiles, and checks the JSON when the card runs:

```swift
import PaperPlane
import PaperPlaneAgent

let toolbox = try AgentToolbox(
    manifest: HostManifest(json: """
    {
      "actions": {
        "book_flight": {
          "description": "Books a flight",
          "input": {"type": "object", "properties": {"flight": {"type": "string"}}, "required": ["flight"]},
          "output": {"type": "object", "properties": {"confirmation": {"type": "string"}}, "required": ["confirmation"]}
        }
      }
    }
    """),
    tools: ["book_flight": { call in
        .object(["confirmation": .string("QX7 for \(call.input["flight"]?.string ?? "")")])
    }],
    approve: { call in await askTheUser(about: call) }
)

let conversation = AgentConversation(model: myModel, toolbox: toolbox)
for try await update in conversation.send("Book flight TP 204") {
    if case .card(let card) = update {
        show(ProgramSession(card.program, capabilities: toolbox.capabilities()))
    }
}
```

`myModel` is your adapter to any provider that streams text. `askTheUser` and `show` are your app's own UI. The card the model writes calls the tool like any async Swift function:

```swift
let reply = try await Host.call("book_flight", payload: JSONEncoder().encode(BookFlightInput(flight: "TP 204")))
status = try JSONDecoder().decode(BookFlightOutput.self, from: reply).confirmation
```

```mermaid
sequenceDiagram
    participant User
    participant App as Your app
    participant Model
    participant Card as Live card
    User->>App: "Book flight TP 204"
    App->>Model: instructions and message
    Model-->>App: text and a Swift card, streamed
    App->>Card: compile, repair if needed, show
    User->>Card: taps Book
    Card->>App: Host.call("book_flight", JSON)
    App->>User: Allow this action?
    User-->>App: Approve
    App-->>Card: checked JSON reply
    App->>Model: card state and results, with the next message
```

Follow the [PaperPlaneAgent guide](Sources/PaperPlaneAgent/PaperPlaneAgent.md#connect-a-model) to write the adapter, or select **Booking Agent** in the [demo host](Sources/PaperPlaneShowcase/PaperPlaneShowcase.md) to see it run offline. So far it has been tested with scripted replies, not with a live model.

### Teach your agent with the built-in skill

Everything a model needs to know to answer with cards is in one [skill](Sources/PaperPlaneAgent/Skill/render-cards/SKILL.md) that ships inside `PaperPlaneAgent`. It covers when to show a card, how to write it, and how JSON goes in and comes back. Any chat app with Paper Plane built in can hand it to its agent, with the types and calls from its own manifest added.

`AgentConversation` uses it automatically. If your agent loads skills from a folder, write it there:

```swift
try AgentSkill(manifest: toolbox.manifest).write(toSkillsFolder: skillsFolder)
```

See [The skill](Sources/PaperPlaneAgent/PaperPlaneAgent.md#the-skill) for agents that run on a server.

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
| Connect a language model, its tools and approvals | [PaperPlaneAgent](Sources/PaperPlaneAgent/PaperPlaneAgent.md) |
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
