# paperplane

Run `swift run paperplane` followed by a command from a checkout on macOS. If you have prebuilt the SwiftSyntax frameworks, use the [development environment](../../Docs/Development.md#build-and-test-a-checkout).

## Check, run or render

```sh
swift run paperplane check Examples/ios/timeline.swift --platform ios
swift run paperplane render Examples/timeline.swift timeline.png --live
```

The first command validates the source against iOS bindings. The second writes a macOS screenshot to `timeline.png`.

| Command | Result |
|---|---|
| `check <file.swift> [--platform ios\|macos] [--manifest <file>]` | Checks source and reports diagnostics. With a [host manifest](../Engine/Engine.md#host-manifest), it also checks the names of data and actions. A literal URL outside the allowlist produces a `networkNotAllowed` warning. Only `check` supports validation for another platform. |
| `run <file.swift>` | Executes top-level code, prints output and builds the root once if the program has a `ContentView`. |
| `render <file.swift> <image.png> [--live] [--size 900x600]` | Draws a PNG. Set a frame for views such as split views that need a proposed size. |
| `skill [--manifest <file>]` | Prints the skill that teaches an agent to write cards. See [Print the skill](#print-the-skill). |
| `bench <file.swift> [--engine-only]` | Measures median compilation over 50 runs and execution over five. For a root view it also measures view builds and rebuilds. Use `--engine-only` to skip window timings. |

A program with tasks, `--live` or `--size` uses an offscreen window for rendering. The CLI waits for tasks to settle. If a task or timer remains alive after three seconds, it captures the current screen and prints a note on standard error.

Use a release build for [benchmarks](../../Benchmarks/Benchmarks.md). Window timings include the first frame, a button press to the next frame and the longest main-thread stall.

## Print the skill

An app that embeds Paper Plane gives its agent the [render-cards skill](../PaperPlaneAgent/PaperPlaneAgent.md#the-skill). When that agent runs outside the app, for example on a server, generate the file from the app's manifest and deploy it with the agent:

```sh
mkdir -p skills/render-cards
swift run paperplane skill --manifest app.json > skills/render-cards/SKILL.md
```

Without `--manifest`, the skill says that the app provides no data and no actions.

## Shared inputs

For `check`, `run`, `render` and `bench`, repeat these options as needed. Each module name must be unique.

| Option | Input |
|---|---|
| `--include <path>` | A library Swift file or directory of files to compile alongside the entry file. |
| `--module <directory>` | An importable module named after the directory. The loader reads Swift files recursively and checks module resources. |
| `--package <Name.paperplane>` | A design-system package produced by `add`. |

## Network and location

`check` uses `--allow-host` to decide which literal URLs warrant a warning. A headless `run` uses it to authorize requests. Repeat the flag for each allowed host. Quote wildcard entries such as `'*.example.com'` to prevent shell expansion.

`render`, `bench` and `run` with a `ContentView` keep network access disabled even if you pass `--allow-host`. To fetch data in an interactive view, configure the [host session's network policy](../Engine/Engine.md#network).

`--location 37.33,-122.01` or `PAPER_PLANE_LOCATION` supplies a fixed location to `run`, live rendering, `steps` and `show`. You can append accuracy in meters and a timestamp in seconds since 1970. Use `denied`, `unavailable` or `pending` to exercise failures. The CLI never prompts for your location.

`PAPER_PLANE_HOST_ACCESS` answers `HostData` and `Host` from fixed values. It takes an entry of [host-fixtures.json](../../Conformance/host-fixtures.json), such as `{"host": "{\"book\": \"{}\"}"}`, and approves every call.

## Import a design system

Use a trusted, self-contained SwiftPM package. The importer runs `swift package dump-package`, which evaluates the manifest in SwiftPM's sandbox. The interpreter checks the library source against its [supported subset](../../Docs/SupportedSwift.md).

Before running `add`, check these requirements.

- Use a plain package name, Swift 6 language mode and a declared macOS deployment target. Remove dependencies on external packages and their products.
- Use ordinary library targets without build settings or unsupported target settings. Target directories must exist inside the package and contain no symlinks.
- Declare localized resources with a `defaultLocalization`. Use `.process` for resources. Localized resources using `.copy` or `.embedInCode` are rejected.

Replace the paths with your package and a program that imports its library module.

```sh
swift run paperplane add --spm path/to/MyDesignSystem --output .
swift run paperplane check program.swift --package MyDesignSystem.paperplane
```

The output defaults to the current directory. The importer respects explicit `sources:` lists, copies processed resources including asset catalogs, string catalogs and localization folders, and warns about omitted files. It stages the result and checks a program importing every module for the package's macOS target. Only a successful check replaces an existing package. Replacement requires a `package.json`, and a failed move restores the previous package.

In your host, pass the folder URL and program source to the engine.

```swift
import Engine
import Foundation

func check(_ source: String, packageURL: URL) throws -> CompileResult {
    let package = try DesignSystemPackage(contentsOf: packageURL)
    return compileProgram(source: source, packages: [package])
}
```

## Harness and profiling commands

| Command | Result |
|---|---|
| `time <file.swift> <steps.json>` | Reports the first frame and each step's latency and stall time in a separate process. |
| `steps <file.swift> <steps.json> <directory>` | Writes numbered frames starting with `0.png` and prints program output. Fails if a control is missing, a step never settles, the program stops or the session leaks. |
| `perf <file.swift> <steps.json> [--repeat N]` | Records launch phases, frame and step times, memory, CPU time and a warm first frame for `Scripts/perf-baseline.sh`. Extra passes run between `repeat_start` and `repeat_end` for profiling. |
| `show <file.swift> <seconds>` | Keeps an offscreen window alive for 1 to 600 seconds. Prints output and reports CPU time on standard error. |
| `chains <count> [length]` | Measures memory growth and the cost of drawing distinct modifier chains twice. Length defaults to a random value from 1 through 8. |
| `footprint <list.txt>` | Reads one program path per line. Reports how many programs it drew and the change in process memory. Skips unreadable or unrenderable entries. |
| `compare-images <a.png> <b.png> <ignored-top-rows>` | Compares dimensions and pixels below the specified top rows. Prints the number and bounds of differences, or `identical`. |

## Diagnostics and exit codes

Diagnostics use `file:line:column: code: item` and include an alternative when available. The `run` command reports runtime failures as `file:line:column: trap: message`.

| Status | Meaning |
|---|---|
| 0 | Success |
| 1 | Rejection, runtime trap, failed comparison or failed harness step |
| 2 | Invalid usage or unreadable input |

## Implementation

- [main.swift](main.swift) dispatches commands, runs the engine and renders screenshots. The executable records the installed SDK so SwiftUI uses the same layout behavior as a host built with Xcode. See [SDK updates](../../Docs/Development.md#swiftsyntax-and-sdk-updates).
- [SkillCommand.swift](SkillCommand.swift) implements `skill` and reads manifests.
- [LibraryInputs.swift](LibraryInputs.swift) loads libraries, modules and packages. [AddPackageCommand.swift](AddPackageCommand.swift) implements `add`.
- [StepsCommand.swift](StepsCommand.swift) runs interactions. [CompareImages.swift](CompareImages.swift) compares screenshots.
- [PerfCommand.swift](PerfCommand.swift) and [PerfProbe.swift](PerfProbe.swift) measure the UI and process. [ChainGrowthCommand.swift](ChainGrowthCommand.swift) implements `chains` and `footprint`.
