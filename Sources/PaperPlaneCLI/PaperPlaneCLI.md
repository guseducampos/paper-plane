# paperplane

A command-line tool for working on the engine without a host app. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

The `paperplane` executable:

| Command | What it does |
|---|---|
| `paperplane run <file.swift> [--include path]... [--module directory]... [--package x.paperplane]... [--allow-host host]... [--location lat,lon]` | Compiles and runs a program (with `--package`, against a design-system package `paperplane add` wrote; `check`, `bench` and `render` take it too, and every command refuses one module given twice by packages or `--module`) (optionally including library `.swift` files or directories via `--include`, and modules via `--module`: every `.swift` file under the directory, recursively, forms a module named after the directory, which the program `import`s and whose `public` declarations it sees, and when the directory holds an asset catalog, a string catalog, an `.lproj` folder or an image, its resources are loaded with `loadModuleResources`, printing every issue and stopping on one; `run`, `check`, `bench` and `render` take it), printing its output. A program with `ContentView` builds its root view once, and a failure prints as `file:line:column: trap: message`, the file, line and column of the `ProgramFailure` |
| `paperplane add --spm <package folder> [--output <folder>]` | Writes `<Name>.paperplane` into the output folder (the current one by default) from a SwiftPM package, building none of its code: it reads the manifest with `swift package dump-package`, which runs `Package.swift` in SwiftPM's sandbox, refuses a package that is not a plain name, depends on other packages or on another package's product, declares no macOS platform, is not built in the Swift 6 language mode, has localized resources without a `defaultLocalization` or copied with `.copy` or `.embedInCode`, a non-library or special target in a library product, a target with build settings or any target setting it does not read, a symbolic link in a target folder, or a target folder that is missing (looked up in the package's first predefined source folder, as SwiftPM does) or leaves the package (symbolic links resolved), copies each library target's `.swift` files (only those its `sources:` list names, when it has one) and its processed resources (declared with `.process`, or asset catalogs, string catalogs and `.lproj` folders SwiftPM processes unasked), warns about other copied resources and other files it leaves out, then loads the folder with `DesignSystemPackage` and compiles a file that imports every module for the package's macOS deployment target, printing every diagnostic. It writes into a staging folder and moves it into place only when every check passes, removes the output folders it created when it fails, replaces an existing `.paperplane` only if it holds a `package.json`, and puts the earlier package back if the move fails |
| `paperplane check <file.swift> [--include path]... [--allow-host host]... [--platform ios\|macos]` | Compiles only, printing diagnostics, and a `warning: networkNotAllowed` line with the line and column of every literal `URL(string:)` whose host the policy refuses. `--platform` checks the program for another platform than the one `paperplane` runs on, against the newest version of it the bindings know; only `check` takes it |
| `paperplane bench [--engine-only] <file.swift> [--include path]...` | Reports median compile time over 50 runs and median run time over 5, exiting with status 1 if the program traps. For a program with `ContentView`, it also reports building and rebuilding the view, and unless `--engine-only` is passed, real UI timings: the first frame, the time from a click on the first button to the drawn frame, and the longest main-thread stall |
| `paperplane time <file.swift> <steps.json>` | Shows the program in a window and prints `first <ms>`, then `step <total ms> <stall ms>` for each step. The UI performance test runs it, so the engine is timed in its own process like the `swiftc` build |
| `paperplane steps <file.swift> <steps.json> <directory>` | Shows the program in a live window as the interactive conformance test does, performs each step, waits until it settles, writes `0.png` for the first frame and `<n>.png` after step `n` into the directory, which it creates, prints the program's output, and fails when a step finds no control or does not settle, the program stops, or the session leaks. A conformance test compares it with the `swiftc` build for a program whose result depends on what SwiftUI remembers within a process, so the engine side runs in a fresh process as the `swiftc` build does |
| `paperplane perf <file.swift> <steps.json> [--repeat N]` | Shows the program in a window as `time` does and prints one `key value` line per measurement for `Scripts/perf-baseline.sh`: time from process start to `main`, application setup, compile, view build, the window and hosting view setup before the first draw, the draw, and the moment the first frame is drawn, measured since the process started; each step's press to frame and longest stall; `phys_footprint`, lifetime peak footprint and processor time after the first frame and after the steps; then a second instance of the same program in the same process, compiled again, as a warm first frame. `--repeat N` runs the steps N more times after the measured pass, alternating typed text with an empty field, between `repeat_start` and `repeat_end` lines, so a profiler can attach |
| `paperplane chains <count>` | Compiles `count` programs, each one distinct random chain of 1 to 8 of 40 common modifiers on a `Text`, an `Image`, a stack or a shape, draws each once in one offscreen window and then each again, and prints the `phys_footprint` growth over the first draws and the median and mean time of a draw of a never-seen chain against a seen one, for the shape `PAPER_PLANE_ERASED_BRIDGE` selects. It measures the runtime type metadata the typed bridge creates for each distinct chain |
| `paperplane show <file.swift> <seconds>` | Shows the program in a live off-screen window for that many seconds, from 1 to 600, with its tasks and timers running, then prints its output and, on standard error, the processor time the process used while it was shown. It measures what an idle or ticking program costs between events |
| `paperplane render <file.swift> <image.png> [--include path]... [--live] [--size 900x600]` | Runs the program, builds `ContentView`, and writes a PNG of it. A program with tasks, or any program with `--live` or `--size`, is shown in a live off-screen window until no task is alive and then drawn, so `.task` results and AppKit-backed controls such as a `TabView`'s bar appear. A program whose tasks are still alive after 3 seconds, such as a ticking timer, is drawn as it is then, with a note on standard error. `--size` places the program in a frame of that size, as a window would, for a program such as a split view with no frame of its own, which would otherwise draw at its ideal size |

Benchmark numbers only mean something from a release build: run `swift build -c release`, then `.build/release/paperplane bench <file.swift>`.

`paperplane` records `macOSSDKVersion` from `Package.swift` as the SDK it was built with; the `ConformanceTests` bundle links `paperplane` and may carry the same flag, which has no effect there because SwiftUI reads the main executable. SwiftUI picks behavior by the SDK an app was built with, and SwiftPM links through `swiftc`, which gives clang no SDK, so without this the linker records the deployment target, `minimumMacOSVersion`, and SwiftUI behaves as for an app built for that system. The measurements below are from when the minimum was macOS 14. A `swiftc` build of the same program, and a host app built with Xcode, record the real SDK. With 14.0, layout ran more passes and re-measured controls: a `ui-rows.swift` press took 120 ms instead of 80 ms, and the first frame drew faster than in a `swiftc` build. A test fails when the recorded SDK differs from the installed one.

## How it works

```mermaid
flowchart LR
    file["file.swift"] --> tool["paperplane"]
    tool --> engine["Engine"]
    engine --> stdout["Program output on stdout"]
    engine --> stderr["Diagnostics and traps on stderr"]
    engine --> exit["Exit code"]
```

`--allow-host` may be repeated; an entry `*.example.com` allows the subdomains of `example.com`. Without it a program has no network. `paperplane run` sends top-level requests through `URLSessionTransport` and prints each refusal.

`--location 37.33,-122.01`, or the environment variable `PAPER_PLANE_LOCATION`, grants the location capability to `run`, `render` and `show` with a `FixedLocationProvider` that answers that coordinate, optionally followed by an accuracy in meters and a time in seconds since 1970, as in `37.33,-122.01,5,1700000000`; without a time each answer is stamped when it is given. The fixture words `denied`, `unavailable` and `pending` make every call fail or wait. An invalid value exits with status 2 and a message, from the flag or the variable alike; an empty `PAPER_PLANE_LOCATION` counts as unset, which the iOS script relies on for programs without a fixture. The provider's timeout is 3 seconds, and after one timeout later top-level calls fail at once, so `pending` holds the main thread at most 3 seconds. Without either, a program that calls `Location.current()` is denied, and `run` prints each refusal as `file: location refused (reason)`. For a program with a view it prints them too, but none can occur there today: `run` builds the view once and starts no task, and `Location.current()` needs an async context, so the printing is kept for a later path that runs tasks. `paperplane` never asks CoreLocation.

Diagnostics print as `file:line:column: code: item`, followed by an alternative in parentheses if one exists.

| Exit code | Meaning |
|---|---|
| 0 | Success |
| 1 | Rejected or trapped, or for `time`, a step found no control, changed nothing, or the session leaked |
| 2 | Bad usage or unreadable file |

## Files

- `main.swift`: all of the above except `perf` and `chains`.
- `LibraryInputs.swift`: the library files, module directories and packages that `--include`, `--module` and `--package` add to a program.
- `AddPackageCommand.swift`: `paperplane add --spm`.
- `PerfCommand.swift`: `paperplane perf`.
- `ChainGrowthCommand.swift`: `paperplane chains`.
- `PerfProbe.swift`: the process measurements `paperplane perf` prints: time since the process started, the first run-loop entry after the first draw, `proc_pid_rusage` footprint, peak footprint and processor time. `Scripts/perf-baseline.sh` compiles the same file into the `swiftc -O` builds and the web host, so the three sides measure alike.
