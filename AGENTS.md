# Dynamic UI

Agents answer chat requests with disposable native apps: a step-by-step tutorial, a receipt splitter, a spending dashboard. The agent writes Swift and SwiftUI source. This project's interpreter, written in Swift, runs that source inside a host app and renders real SwiftUI views, with no compile step. A generated app should appear in moments and feel like it was built for the Mac.

## Scope

- Build the interpreter first. The chat UI, agent integration, the brand package format and iOS are out of scope until the user asks for them.
- Target the Mac, distributed outside the Mac App Store. App Review Guideline 2.5.2 bars executing code that changes an app's features, so an App Store release is not a current goal.
- Keep engine targets free of AppKit so an iOS host stays possible.
- Generated apps need SwiftUI, Swift Charts, state, API calls and location. Prioritize work that serves these.

## Toolchain

- Swift 6.3 with SwiftPM, minimum macOS 14. Use Swift 6 language mode.
- SwiftSyntax is the only approved dependency, and its version tracks the toolchain (603.x for Swift 6.3). Ask the user before adding another.
- No package exists yet. Add the real build, test and benchmark commands here when `Package.swift` lands.

## Architecture

Source runs through five stages: parse, resolve, compile, run, bridge.

- **Parse:** use SwiftSyntax. It tolerates incomplete source and parses incrementally, which streaming depends on.
- **Resolve:** resolve every name, overload, implicit member such as `.blue`, generic and protocol extension statically, before anything runs. Runtime type checks are not a fallback for failed resolution, because wrong guesses produce wrong behavior with no error.
- **Compile:** lower resolved code to bytecode, then discard the syntax tree. It costs about five times the memory of a compact AST and is slow to execute directly.
- **Run:** use a bytecode VM with heap-allocated frames so execution can suspend and resume. `body` runs to completion synchronously. `.task`, async functions and event handlers run as coroutines that suspend at `await`.
- **Bridge:** generate calls into SwiftUI, Swift Charts and Foundation from `.swiftinterface` files. Hand-written bridges need a stated reason, because hand-maintained name tables drift from the SDK and hide gaps.

Make each stage a separate SwiftPM target with one-way dependencies. The VM and bridges do not depend on SwiftSyntax.

## Language contract

- The dialect is real Swift. Every program the engine accepts also compiles with `swiftc` and behaves the same. Capability and brand APIs are declared in stub modules so this stays true.
- Reject what cannot be matched exactly. A program that runs with different semantics is worse than one that fails.
- Every unsupported syntax, API, modifier and argument produces a diagnostic. Nothing is skipped silently, and no switch over API names has a default that does nothing.
- Diagnostics are read by agents. Each one gives the line, column, the unsupported item and, where one exists, a supported alternative.
- Validation reports success only for programs that will render as written.

## State and rendering

- Emit real SwiftUI views. Do not reimplement layout, diffing or controls.
- SwiftUI owns state. Each interpreted view is hosted by a native view whose storage follows SwiftUI's identity rules, so a child's `@State` survives a parent re-render.
- Preserve structural identity across `if`, `switch` and `ForEach`, so state and animations behave as in compiled code.
- Support `@State`, `@Binding`, `@Observable`, `@Environment`, result builders and generic containers such as `Card<Content: View>`.

## Capabilities and safety

Treat every program as untrusted, since model output can be shaped by prompt injection from content the agent read.

- Programs reach the system only through capabilities the host grants. They have no file, process or dynamic-loading access.
- Capabilities are async Swift APIs with narrow surfaces, for example `try await Location.current()`, instead of raw frameworks and delegate classes.
- The host owns permission prompts and secrets. Secrets never enter interpreted code.
- Location and network together can exfiltrate data, so each generated app needs visible consent and an allowlist of domains.
- Enforce limits on steps, call depth and memory. No input may crash the host or hang the main thread.

## Performance

Performance is a product requirement. Measure in release builds on the benchmark suite. Targets below are for a 500-line program on an M1 Pro, and changing one needs the user's approval.

- Parse, resolve and compile finish within 10 ms.
- The main thread never stalls longer than 16 ms, including during network calls and streaming. Awaiting work suspends a coroutine and never blocks a thread.
- Each streamed chunk is processed within one 16 ms frame, using incremental parsing.
- A performance claim in a commit or report includes its benchmark result.

## Streaming

Compile at declaration granularity, so a completed declaration can render before the rest of the source arrives.

## Design systems

Generated code is brand-neutral and uses semantic values such as `.font(.title2)` and `.tint`, so any app can be rebranded without regenerating it. Bridges resolve fonts, colors and chart palettes through a token lookup from the start, because SwiftUI environment styling does not reach explicit text styles or Swift Charts series colors.

## Testing

- Differential tests are the definition of correct. Each conformance program is compiled with `swiftc` and run by the interpreter, then their output and rendered images are compared.
- New language or API support starts with a failing conformance program.
- A feature is done when its conformance programs pass and every unsupported variant has a test for its diagnostic.
- Report the commands run and their results.

## Gotchas

- Force a light appearance and an opaque background in rendered test snapshots. In dark mode, primary text is white and disappears on a transparent background, which looks like a rendering failure.
- A clean release build takes about four minutes because of SwiftSyntax, so allow a long timeout.
- Debug-build timings are not benchmark data.

## Conventions

- Do not write comments in code. Make intent clear through naming, small functions and structure. Leave existing comments alone unless a change makes them wrong.
- Existing interpreters such as Kiln, SwiftScript and Bitrig's writeups are reference material. Do not copy their code without checking its license and asking the user.
- Keep this file the only project instruction file. Claude Code skips `AGENTS.md` when a `CLAUDE.md` or `CLAUDE.local.md` is present.
