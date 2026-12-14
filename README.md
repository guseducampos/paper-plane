<img src="assets/icon.svg" width="64" height="64" alt="">

# Dynamic-UI

Dynamic-UI interprets a subset of Swift and SwiftUI inside a host app. It turns source into bytecode and renders native SwiftUI views without invoking the Swift compiler for each program. The host controls access to the network, location and host data.

Dynamic-UI is pre-release. There are no tagged versions, and the API can change between commits.

## Use the interpreter

Choose a SwiftPM library for your host. Both support macOS and iOS. The [showcase app](Sources/DUIShowcase/README.md) is an optional example.

| Product | Use it for | Entry point |
|---|---|---|
| [Engine](Sources/Engine/README.md) | Run Swift, validate source or inspect diagnostics without a window | `runProgram(source:)` |
| [DynamicUI](Sources/DynamicUI/README.md) | Embed interactive SwiftUI with state, actions and tasks | `compileProgram(source:)` → `ProgramSession` → `makeProgramModel()` → `ProgramView` |

Add the package to your `Package.swift` with `.package(url: "https://github.com/guseducampos/dynamic-ui.git", branch: "main")`. Add `.product(name: "Engine", package: "dynamic-ui")` or `.product(name: "DynamicUI", package: "dynamic-ui")` to your target, and import the product you chose. For a checkout on disk, use `.package(name: "DynamicUI", path: "../dynamic-ui")` and `package: "DynamicUI"`. You need Xcode 27 with Swift 6.4. The package builds SwiftSyntax, its only dependency, from source, so the first build takes a few minutes.

Try the [independent package](Integration/Standalone/Package.swift) from the repository root. It depends on this package the way your host would, and needs no setup.

```sh
swift run --package-path Integration/Standalone Headless
swift run --package-path Integration/Standalone ViewHost
```

[Headless](Integration/Standalone/Sources/Headless/main.swift) prints `42` and checks a rejected program. [ViewHost](Integration/Standalone/Sources/ViewHost/main.swift) renders a SwiftUI counter offscreen, invokes its button action twice through the model, checks that the pixels change each time, closes the session, checks that it left no program memory and prints `Counter reached 2`. Neither opens a window. For a graphical demonstration, run `swift run DUIShowcase`.

## Render a screen with the CLI

Use Xcode 27 with Swift 6.4 and the macOS and iOS SDKs. The deployment targets are macOS 26 and iOS 26. From the repository root, check the selected toolchain.

```sh
swift --version
```

If Swift reports an older compiler, set `DEVELOPER_DIR` to your Xcode 27 installation’s `Contents/Developer` directory. If you build the project often, [Toolchain](AGENTS.md#toolchain) describes prebuilt SwiftSyntax frameworks that cut a clean build from minutes to seconds, and the SDK update steps.

Try the [timeline example](Examples/timeline.swift) on macOS. It uses local data and needs no capability grants.

```sh
swift run dui check Examples/timeline.swift
swift run dui render Examples/timeline.swift .build/timeline.png --live
```

The check exits successfully without diagnostics. Open `.build/timeline.png` to see the [Home timeline](Examples/screenshots/timeline.png) with four posts and a Compose button. To try your own view, replace the input path with a Swift file defining `struct ContentView: View` that can be created with no arguments.

## Check a change

Run `swift test` for the macOS suite, including [comparisons with compiled Swift](Tests/ConformanceTests/README.md). The suite needs the prebuilt SwiftSyntax frameworks, because its caps on compile time are measured with them: run `Scripts/build-swiftsyntax-frameworks.sh` once, about 9 minutes, then `export DYNAMIC_UI_SWIFTSYNTAX_FRAMEWORKS=1` in the shell you build and test in. The [iOS simulator checks](AGENTS.md#toolchain) run separately. After changing a library product, its public API or the [standalone examples](#use-the-interpreter), also run the consumer check.

```sh
Scripts/check-standalone.sh
```

It builds the examples in an empty build folder, `.build/standalone-check`, so nothing from an earlier build can hide a break, runs both and checks what they print. It also checks that `Headless` links no UI framework and that the build compiled no demo, CLI or test harness module. The examples are a separate package so that they can only use public APIs. The script always builds SwiftSyntax from source, as a package that depends on this one does. Expect `standalone check passed`.

To see how the interpreter reports unsupported Swift, run this negative check.

```sh
swift run dui check Conformance/Rejected/actor-declaration.swift
```

Expect exit status 1 and `unsupportedSyntax: actor declaration` at line 1, column 1.

## Explore the project

- Try [more examples](Examples/README.md) or interact with programs in the [showcase app](Sources/DUIShowcase/README.md).
- Use the [CLI reference](Sources/dui/README.md) to include library files, check an iOS program or supply a location fixture.
- Follow a program through the [interpreter stages](Docs/Architecture.md) or start with the [Engine API](Sources/Engine/README.md) to embed it in a host.
- Measure performance with the [release benchmarks](Benchmarks/README.md).

## Known differences and limits

Every program the interpreter accepts also compiles with `swiftc`, and the interpreter rejects, with a diagnostic, what it cannot run the same way. [Rejected programs](Conformance/Rejected) holds programs it refuses, each with the diagnostic it must report. The exceptions are written down:

- [State and rendering](AGENTS.md#state-and-rendering) lists the accepted differences in state and timing, for generic views, lazy rows and chains of updates, and [Capabilities and safety](AGENTS.md#capabilities-and-safety) the accepted difference in callback order on iOS's native navigation stack.
- [Known divergences](Conformance/KnownDivergences) holds programs for some of them. The others are pinned by the tests and comparisons those sections name.
- [Pending](Docs/Pending.md) lists what is still open, including invalid Swift the interpreter accepts and valid Swift it refuses.
- [Capabilities and safety](AGENTS.md#capabilities-and-safety) lists the limits on what a program can reach and how long it can run.

## Report a problem

Open an issue with the program, the platform and what you expected. Pull requests are not reviewed yet. Report a vulnerability privately, as [Security](SECURITY.md) describes.

## License

Dynamic-UI is available under the [Apache License 2.0](LICENSE).

Created in [T3 Code](https://t3.codes).
