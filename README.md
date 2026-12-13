<img src="assets/icon.svg" width="64" height="64" alt="">

# Dynamic-UI

Dynamic-UI interprets a subset of Swift and SwiftUI inside a host app. It turns source into bytecode and renders native SwiftUI views without invoking the Swift compiler for each program. The host controls access to the network, location and host data.

## Use the interpreter

Choose a SwiftPM library for your host. Both support macOS and iOS. The [showcase app](Sources/DUIShowcase/README.md) is an optional example.

| Product | Use it for | Entry point |
|---|---|---|
| [Engine](Sources/Engine/README.md) | Run Swift, validate source or inspect diagnostics without a window | `runProgram(source:)` |
| [DynamicUI](Sources/DynamicUI/README.md) | Embed interactive SwiftUI with state, actions and tasks | `compileProgram(source:)` → `ProgramSession` → `makeProgramModel()` → `ProgramView` |

For a local SwiftPM dependency, add `.package(name: "DynamicUI", path: "../dynamic-ui")` with the path to your checkout. Add `.product(name: "Engine", package: "DynamicUI")` or `.product(name: "DynamicUI", package: "DynamicUI")` to your target. Import the product you chose.

Try the [independent package](Integration/Standalone/Package.swift) from the repository root with Xcode 27 and Swift 6.4. These commands build the pinned SwiftSyntax sources and work without prebuilt frameworks. Set the same environment variable when resolving and building your own package from source.

```sh
DYNAMIC_UI_SWIFTSYNTAX_FROM_SOURCE=1 swift run --package-path Integration/Standalone Headless
DYNAMIC_UI_SWIFTSYNTAX_FROM_SOURCE=1 swift run --package-path Integration/Standalone ViewHost
```

[Headless](Integration/Standalone/Sources/Headless/main.swift) prints `42` and checks a rejected program. [ViewHost](Integration/Standalone/Sources/ViewHost/main.swift) renders a SwiftUI counter offscreen, invokes its button action twice through the model, checks that the pixels change each time, closes the session, checks that it left no program memory and prints `Counter reached 2`. Neither opens a window. For a graphical demonstration, run `swift run DUIShowcase` after the setup below.

## Render a screen with the CLI

Use Xcode 27 with Swift 6.4 and the macOS and iOS SDKs. The deployment targets are macOS 26 and iOS 26. From the repository root, check the selected toolchain and build the pinned SwiftSyntax frameworks once.

```sh
swift --version
Scripts/build-swiftsyntax-frameworks.sh
```

If Swift reports an older compiler, set `DEVELOPER_DIR` to your Xcode 27 installation’s `Contents/Developer` directory before running the script. It fetches SwiftSyntax and builds macOS, iOS simulator and iOS device slices under `Vendor/SwiftSyntax`. Rerun it after a compiler or SwiftSyntax version change. See [Toolchain](AGENTS.md#toolchain) for the source-build option and SDK update steps.

Try the [timeline example](Examples/timeline.swift) on macOS. It uses local data and needs no capability grants.

```sh
swift run dui check Examples/timeline.swift
swift run dui render Examples/timeline.swift .build/timeline.png --live
```

The check exits successfully without diagnostics. Open `.build/timeline.png` to see the [Home timeline](Examples/screenshots/timeline.png) with four posts and a Compose button. To try your own view, replace the input path with a Swift file defining `struct ContentView: View` that can be created with no arguments.

## Check a change

Run `swift test` for the macOS suite, including [comparisons with compiled Swift](Tests/ConformanceTests/README.md). The [iOS simulator checks](AGENTS.md#toolchain) run separately. After changing a library product, its public API or the [standalone examples](#use-the-interpreter), also run the consumer check.

```sh
Scripts/check-standalone.sh
```

It builds the examples in an empty build folder, `.build/standalone-check`, so nothing from an earlier build can hide a break, runs both and checks what they print. It also checks that `Headless` links no UI framework and that the build compiled no demo, CLI or test harness module. The examples are a separate package so that they can only use public APIs. The script uses the prebuilt SwiftSyntax frameworks, or the pinned sources when `DYNAMIC_UI_SWIFTSYNTAX_FROM_SOURCE` is set. Expect `standalone check passed`.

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

Created in [T3 Code](https://t3.codes).
