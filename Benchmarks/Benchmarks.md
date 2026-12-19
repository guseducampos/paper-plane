# Benchmarks

Fixed benchmark programs measuring Paper Plane's compile latency, VM throughput, SwiftUI view-tree construction, and real interactive UI performance on Apple Silicon. Always measure from a release build.

## Running the Benchmarks

Run the full automated suite and diff against the saved baseline in `Benchmarks/baselines/current.json`:

```sh
Scripts/bench-suite.sh --compare Benchmarks/baselines/current.json
```

Or run individual benchmarks directly:

```sh
swift build -c release
.build/release/paperplane bench Benchmarks/compile-500-lines.swift
.build/release/paperplane bench Benchmarks/vm-loop-and-recursion.swift
.build/release/paperplane bench Benchmarks/vm-object-properties.swift
.build/release/paperplane bench Benchmarks/view-tree.swift
.build/release/paperplane bench Benchmarks/ui-rows.swift
.build/release/paperplane bench Benchmarks/ui-long-action.swift
.build/release/paperplane bench Benchmarks/ui-dashboard.swift
.build/release/paperplane bench Benchmarks/ui-settings-form.swift
.build/release/paperplane bench Benchmarks/ui-editable-rows.swift
.build/release/paperplane bench Benchmarks/ui-ring.swift
.build/release/paperplane bench Benchmarks/ui-animated-toggle.swift
.build/release/paperplane bench Benchmarks/ui-text-rows.swift
.build/release/paperplane bench Benchmarks/vm-state-writes.swift
.build/release/paperplane bench Benchmarks/vm-animation-scopes.swift
```

After changing `EngineVM`, run `Scripts/check-vm-access-checks.sh` to verify that `Machine.run`, `Machine.viewNode`, and hot binding/library paths keep zero runtime exclusivity checks (`swift_beginAccess`), keep `pushFrame` inlined, and compile conditional jumps as branches rather than selects.

### What Each Metric Measures

- **Compile (parse / resolve / emit):** time to parse with SwiftSyntax, statically resolve types and SDK availability, and lower to bytecode. On the 500-line program, parse is ~37%, resolve ~53%, and emit under 10%.
- **View / Rebuild:** executing the program to build `ContentView` into a `ViewNode` tree, and rebuilding it after pressing the first button in a live session.
- **First frame:** running the program, building the root view, and laying out and drawing it in a real off-screen window.
- **Press to frame:** a real click on the first button through event dispatch, sliced execution, rebuild, SwiftUI update, and draw.
- **Longest stall:** the longest continuous stretch the main thread does not return to the run loop during those presses.

Take the median of five runs (UI timings vary with WindowServer and background load). `swift test` also verifies these programs against compiled `swiftc` builds (see `Tests/ConformanceTests/ConformanceTests.md`).

## Release Baselines (Apple M1 Pro)

Measured on an Apple M1 Pro (macOS 27.2, Swift 6.4.2), saved in `Benchmarks/baselines/current.json`:

| Program | Workload | Compile | View / Rebuild | First Frame / Press / Stall |
|---|---|---|---|---|
| `cold-check-empty` | Cold CLI startup + empty check | 19.6 ms wall | — | — |
| `cold-check-500-lines` | Cold CLI startup + 500-line check | 22.8 ms wall | — | — |
| `compile-500-lines.swift` | Parse, resolve, emit 500 lines | **3.20 ms** (1.18 / 1.68 / 0.30) | — | — |
| `vm-loop-and-recursion.swift` | 100M loop iterations + `fib(35)` | 0.10 ms | **1,533 ms** run | — |
| `vm-object-properties.swift` | 100 objects × 100k property reads/writes | 0.26 ms | **181.2 ms** run | — |
| `vm-state-writes.swift` | 5M `@State` + `@Observable` writes | 0.18 ms | 0.01 / **76.6 ms** | 1.89 / 105.5 / 10.1 ms |
| `vm-animation-scopes.swift` | 10k `withAnimation { }` scopes | 0.16 ms | 0.01 / **1.19 ms** | 2.35 / 9.32 / 4.43 ms |
| `view-tree.swift` | 2,048-button stress tree | 0.35 ms | **1.54 / 1.63 ms** | 495.9 / 128.2 / 104.5 ms |
| `ui-dashboard.swift` | Stat cards, Swift Chart, search over 120 rows | **1.89 ms** | **0.40 / 0.45 ms** | 23.6 / 19.9 / 20.6 ms |
| `ui-settings-form.swift` | 40-row form with toggles, fields, `switch`, `if let` | **1.18 ms** | **0.13 / 0.12 ms** | 9.19 / 11.1 / 9.51 ms |
| `ui-rows.swift` | 200 rows with toggles, `if`, button, text field | 0.46 ms | **0.49 / 0.51 ms** | 102.4 / 81.6 / 80.1 ms |
| `ui-text-rows.swift` | 1,000 text rows, button toggling row 500 | 0.44 ms | 1.98 / 2.25 ms | 62.2 / 43.9 / 39.7 ms |
| `ui-editable-rows.swift` | 200 editable `ForEach($chores)` rows (`onDelete`, `onMove`) | 0.45 ms | 0.31 / 0.28 ms | 43.1 / 76.1 / 74.7 ms |
| `ui-animated-toggle.swift` | 60 rows with transitions & 2 animation groups | 0.54 ms | 0.12 / 0.29 ms | 5.47 / 23.6 / 17.6 ms |
| `ui-ring.swift` | Custom `Shape` ring running `path(in:)` per press | 0.53 ms | 0.01 / 0.004 ms | 2.47 / 6.84 / 2.94 ms |
| `ui-long-action.swift` | 3M-step action sliced for responsiveness | 0.25 ms | 0.01 / 20.8 ms | 2.91 / 37.1 / **10.1 ms** |
| `ui-lazy-simple-rows-10000.swift` | 10,000 lazy `Text` rows (`LazyVStack`) | 0.35 ms | 0.01 / 0.003 ms | **3.59 / 7.07 / 3.21 ms** |
| `ui-lazy-toggle-rows-10000.swift` | 10,000 lazy toggle rows (`LazyVStack`) | 0.46 ms | 0.01 / 0.003 ms | **5.77 / 7.02 / 3.88 ms** |
| `ui-lazy-string-keys-100000.swift` | 99,990 string-keyed lazy rows + top insert | 0.32 ms | 19.2 / 5.82 ms | 25.8 / 30.7 / 24.3 ms |
| `ui-list-rows-1000.swift` | 1,000 lazy rows in a `List` | 0.53 ms | 0.05 / 0.02 ms | 26.3 / 9.01 / 10.7 ms |

### Example programs

These are historical release medians on Apple Silicon for the [examples](../Examples/Examples.md) listed below. The bike example was outside this run. Cold check includes CLI startup. Compile covers parsing, resolution and bytecode emission. First view measures the engine's work to build the view tree. First frame includes layout and drawing. For programs that fetch data in a task, this measures the loading screen.

| App | Lines | Cold `check` | Compile | First view | First frame | Press to frame | Longest stall |
|---|---|---|---|---|---|---|---|
| `timeline.swift` | 212 | 23 ms | 2.74 ms | 0.11 ms | 12.9 ms | 5.3 ms | 30.9 ms |
| `hacker-news.swift` (literal) | 212 | 30 ms | 2.63 ms | 0.02 ms | 2.1 ms | — | — |
| `feed-reader.swift` | 188 | 20 ms | 2.88 ms | 0.15 ms | 28.7 ms | — | — |
| `landmarks.swift` | 198 | 23 ms | 2.35 ms | 0.15 ms | 17.1 ms | 5.6 ms | 3.5 ms |
| `scrums.swift` | 257 | 24 ms | 3.69 ms | 0.07 ms | 4.9 ms | 13.5 ms | 8.9 ms |
| `food-truck.swift` | 223 | 20 ms | 3.21 ms | 0.37 ms | 23.4 ms | — | — |
| `weather.swift` (literal) | 206 | 25 ms | 2.92 ms | 0.05 ms | 2.5 ms | — | — |
| `reminders.swift` | 193 | 20 ms | 2.91 ms | 0.04 ms | 16.3 ms | — | — |
| `repo-browser.swift` (literal) | 201 | 24 ms | 2.98 ms | 0.07 ms | 8.4 ms | 5.7 ms | 35.5 ms |
| `expenses.swift` | 194 | 20 ms | 3.27 ms | 0.16 ms | 19.8 ms | — | — |

### Additional Lazy List & Scroll Benchmarks

| Program | Workload | Result (Apple M1 Pro, Release) |
|---|---|---|
| `ui-list-rows-10000.swift` | 9,990 lazy rows in a `List` | 26–27 ms first frame, 9.4–10.5 ms press |
| `ui-list-links-5000.swift` | 5,000 lazy `NavigationLink(value:)` rows in a `List` | 26.9 ms first frame, 5.61 ms press, 41–45 ms push |
| `ui-list-delete-rows-1000.swift` / `5000` | Lazy `List` rows with `.onDelete` | 1k: 24.4 ms first frame, 9.5 ms press, 14.1 ms delete; 5k: 21.5 / 11.7 / 17.9 ms |
| `ui-lazy-on-appear-rows.swift` | 5,000 lazy rows writing state in `onAppear` (25 × 600pt steps) | 14.5 ms/step, 11.7 ms mean stall (14.7 ms worst), 1 render/step |
| `ui-lazy-expensive-rows.swift` | 10,000 heavy rows (15k steps each, 300pt steps) | 124.6 ms/step, 10.5 ms longest stall (sliced past 4 ms turn cap) |
| `ui-lazy-rows-under-a-heavy-screen.swift` | 300 eager toggle rows beside a 1,000-row lazy list | 44 ms/step, 39 ms longest stall |

### Key Architecture Optimizations

- **Compiler (`EngineParse`, `EngineResolve`, `EngineCompile`):** reusable large-stack `CompilationPool` worker threads, zero-copy source slicing for diagnostics, pre-split O(1) SDK lookup tables, and direct-to-target bytecode emission for non-mutating initializers.
- **Bytecode VM (`EngineVM`):** single contiguous tail-allocated `StorageObject` (32 B header, one allocation instead of three), 64-bit `modifiedSlots` fast path, zero `swift_beginAccess` calls in `Machine.run` and `Machine.viewNode`, fused loop compare-and-branch opcodes, and ~8 ms main-thread work slicing.
- **SwiftUI Bridge (`EngineSwiftUI`):** immutable session state boxed into `RenderShared` (2 retains / 96 B per context copy instead of 33 retains / 1,072 B), typed child packing (`BridgeShape.typedChildren`), unchanged subtree sharing (`NodeSharing`), bounded LRU `Path` cache in `ShapeDrawer`, on-demand lazy row leasing for lazy stacks/grids/`List`, and in-pass binding-write rendering.

## Comparison: Paper Plane vs. Compiled SwiftUI (`swiftc -O`), AppKit, and Web

Measured on an Apple M1 Pro (16 GB, macOS 27.2.1, macOS SDK 27.2, Swift 6.4.2). Every number is the median of 7 runs after 2 warm-up runs, alternating all five implementations (`engine`, `swiftc -O`, hand-written `AppKit`, `WKWebView` vanilla JS, and `WKWebView` React 18.3.1), with each run starting a fresh process. Numbers marked with a spread varied by more than 15% across the 7 runs.

```sh
Scripts/perf-baseline.sh            # build, measure, print tables (~75 minutes on a quiet machine)
Scripts/perf-baseline.sh profile    # Time Profiler for engine and swiftc -O
Scripts/perf-baseline.sh report     # reprint tables from .build/perf/raw/latest
PERF_ONLY="ui-dashboard ui-rows" PERF_RUNS=5 Scripts/perf-baseline.sh
```

The script waits until the load average is below 3 (`PERF_MAX_LOAD`) and writes raw runs to `.build/perf/raw/`, Markdown tables to `.build/perf/results.md`, structured summaries to `.build/perf/results.json` and `.build/perf/results.tsv`, and Time Profiler traces to `.build/perf/profiles/`.

### The sides

- **engine:** `paperplane perf <file> <steps>`, built by `swift build -c release`. It compiles the source, shows `LiveProgram` in an off-screen borderless window, and drives the steps with `LiveProgram.measure`, as `paperplane time` does.
- **swiftc -O:** the same source compiled with `swiftc -O -wmo -g -swift-version 6 -target arm64-apple-macos26.0` and the installed SDK, together with `Sources/ViewSnapshot/ViewSnapshot.swift`, `Sources/PaperPlaneCLI/PerfProbe.swift` and `Scripts/perf/NativePerfDriver.swift`, with `Button`, `Toggle` and `TextField` aliased to the recording controls, as `NativeCompiler.compiledTimed` does but in release. Both binaries record minimum OS 26.0 and SDK 27.2 (`otool -l`, `LC_BUILD_VERSION`). `-g` adds only debug information, so inlined frames such as `LiveSnapshot.fit()` show in profiles. Builds are cached under `.build/perf/native/`.
- **AppKit:** `Benchmarks/appkit/<program>.swift`, the same screen written by hand in AppKit, compiled with the same `swiftc` flags together with `Sources/PaperPlaneCLI/PerfProbe.swift` and `Scripts/perf/AppKitPerfDriver.swift`. Plain stacks are `NSStackView`s under Auto Layout, the lists are view-based `NSTableView`s that reuse their cells, and an action changes only the views it affects, as the vanilla web pages do. There is no AppKit `ui-dashboard`, because Swift Charts has no AppKit counterpart. Builds are cached under `.build/perf/appkit/`.
- **web:** `Scripts/perf/webhost/main.swift`, compiled with the same `swiftc` flags, puts one `WKWebView` in an off-screen borderless window of the size the `swiftc -O` build fits its content to (`.build/perf/sizes/`), loads `Benchmarks/web/<program>/index.html` (vanilla) or `react.html` (React 18.3.1 production builds from `Benchmarks/web/vendor/`), and drives the same step list. It turns off WebKit's window occlusion detection and hidden-page throttling through private preference keys, so `requestAnimationFrame` runs at 60 Hz off screen: the page measures a median frame interval of 17 ms (1 ms timer resolution) in every run.

`Sources/PaperPlaneCLI/PerfProbe.swift` holds the measurements all three share: the time since the process started (`sysctl` `KERN_PROC_PID` start time against `gettimeofday`), `proc_pid_rusage` `ri_phys_footprint`, `ri_lifetime_max_phys_footprint` and user plus system time.

The two React files were downloaded once from cdnjs (`https://cdnjs.cloudflare.com/ajax/libs/react/18.3.1/umd/react.production.min.js` and `.../react-dom/18.3.1/umd/react-dom.production.min.js`), checked for the `@license React` banner and the version string `18.3.1`, and are loaded only by the benchmark pages:

| File | Bytes | SHA-256 |
|---|---|---|
| `react.production.min.js` | 10,751 | `d949f1c3687aedadcedac85261865f29b17cd273997e7f6b2bfc53b2f9d4c4dd` |
| `react-dom.production.min.js` | 131,835 | `35f4f974f4b2bcd44da73963347f8952e341f83909e4498227d4e26b98f66f0d` |

### How the AppKit side is driven

- The driver finds `PerfButton`, `PerfCheckbox` and `PerfTextField` views that are in the window and not hidden, and numbers each kind top to bottom, then left to right, which gives the step lists the same controls as on the other sides.
- An `NSButton` tracks the mouse in an event loop of its own until the mouse-up arrives, so the driver posts the mouse-up to the application's queue and then sends the mouse-down to the window. The press time starts before the mouse-down, where the SwiftUI sides start at the mouse-up, so the AppKit press includes its mouse-down handling.
- Text is typed with real key events after the field is made first responder and its text selected.
- The window follows the content's size from the live layout: the content is pinned to the window's top leading corner with zero-size constraints at priority 1. `fittingSize` builds a new layout engine on every call and took 248 ms on the 200-row stack of `ui-rows`, more than the step it would have measured.
- The driver is synchronous and waits by running the run loop. Posting an event to the application's queue stops the main run loop, which ends a program whose `main` is `async`.
- `PERF_APPKIT_SNAPSHOT=<file.png>` writes the window after the steps, to check a screen by eye.

### What each number is

- **Cold start to first frame:** from the kernel's process start time to the first frame. For the engine, the `swiftc -O` build and the AppKit build, the end is the first run-loop entry after `LiveSnapshot`'s first `display()`, caught by a one-shot `CFRunLoopObserver`; it includes dyld, `NSApplication` setup, compiling (engine), building the view, the window and hosting view setup, and the draw. For the web, the end is the host receiving the page's message posted from a `MessageChannel` task queued inside the first `requestAnimationFrame` after the page's initial render (React: from a `useLayoutEffect` of the root), which runs after that frame's style, layout and paint in the WebContent process; it includes launching the WebContent, GPU and Networking processes.
- **First frame in a running process:** the same end, from just after `NSApplication` setup: compile plus everything after it for the engine, everything from creating the window for the `swiftc -O` build, and web view creation plus load for the web.
- **Warm first frame:** after the steps, the first instance is closed, 500 ms pass, and a second instance of the same program is shown in the same process: the engine compiles the source again and builds a new `LiveProgram`, the `swiftc -O` build creates a new `LiveSnapshot` of `ContentView()`, and the web host creates a second `WKWebView` with the same configuration and process pool and loads the page again (WebKit hands it a prewarmed WebContent process).
- **Press to frame:** for the engine and `swiftc -O`, `LiveSnapshot.measure` (the AppKit driver follows the same sequence): from sending the mouse-up (or the first key) to the window, through two quiet 1 ms run-loop ticks, to the end of a forced `fit()` and `display()`. For the web, the host sends the same real `NSEvent` mouse and key events to the window, which WebKit forwards to the WebContent process, and the time runs from sending the mouse-up (or the first key) to the host receiving the page's message posted after the next painted frame (the first `requestAnimationFrame` after the last counted event, then a `MessageChannel` task), so it includes the wait for the next display refresh, up to 16.7 ms, and two process hops. The page also reports the time from its first DOM event of the gesture to a forced synchronous layout after the handlers ran (“page JS+layout”), a lower bound without paint, in whole milliseconds because WebKit coarsens `performance.now()` to 1 ms. Text is typed with real key events into a field that the host first clicks and selects, as `LiveSnapshot` does; toggles are clicks on the checkbox.
- **Longest stall:** the longest gap between 1 ms run-loop ticks of the host's main thread during the steps. The web host's main thread does almost nothing, so for the web the comparable figure is the page's longest event-loop gap, measured by a `MessageChannel` ping loop that runs from the gesture's first event to the painted frame.
- **Footprint:** `phys_footprint` after the first frame and after the steps, and the lifetime peak by the end of the steps. For the web it is the sum over the host and every `com.apple.WebKit.*` process that belongs to it (the WebContent process from `WKWebView`'s `_webProcessIdentifier`, the others started after the host, or attributed to it by `responsibility_get_pid_responsible_for_pid`); the peak is the sum of each process's own peak, which need not have happened at the same time. WindowServer memory is counted for no side.
- **CPU time:** user plus system time of the process (for the web, of all its processes) from launch to the first frame, and during the steps.
- **empty:** `Scripts/perf/programs/empty.swift` (`Color.clear` at 360×600) and `Benchmarks/web/empty/`, which load `perf.js` and, for React, both libraries and an empty root, give the fixed cost of a window for each side.

### Step lists

| Program | Window | Steps (`paperplane time` JSON) |
|---|---|---|
| `ui-dashboard.swift` | 560×677 | `[0, 1, 0, {"toggle": 0, "to": false}, {"type": 1, "text": "co"}]`: next period, flag the first row, next period, hide the chart, search “co” |
| `ui-rows.swift` | 360×6593 | `[0, {"type": 0, "text": "hello"}, {"toggle": 1, "to": true}]` |
| `ui-settings-form.swift` | 480×900 | `[{"type": 0, "text": "Ada"}, 0, {"toggle": 2, "to": true}, 1]` |
| `ui-editable-rows.swift` | 360×600 | `[0, {"toggle": 0, "to": true}, 0, {"toggle": 2, "to": false}]`: insert, toggle the new row, insert, toggle `Task 0` |
| `view-tree.swift` | 147×65608 | `[0, 0]` |
| `ui-animated-toggle.swift` | 360×1760 | `[0, 0, 0]` |
| `ui-list-rows-1000.swift` | 400×520 | `[0, 1, 2, 0]`: counter, insert at index 0, `scrollTo` the last row, counter |
| `ui-lazy-toggle-rows-10000.swift` | 400×520 | `[0, {"toggle": 0, "to": true}, 0]`: counter, toggle the first row, counter |

The web pages of the two long-list programs put every row in the DOM inside a scrolling element 400 by 520 pixels, with no virtualization library, as a plain page does, and the React pages do not memoize rows, as the other React pages do not; SwiftUI's `List` and `LazyVStack` build only the rows near the viewport. All lists but `ui-editable-rows` are the ones in `UIPerformanceTests.swift`; that file has none for `ui-editable-rows`, and delete and move are not driven, because `LiveSnapshot` has no swipe or drag step.

### Results

*(Note: In-pass binding-write rendering was added after this five-way capture, improving `ui-rows.swift` press-to-frame from 75.1 ms to **53.7 ms** vs. 48.7 ms for `swiftc -O`, and `ui-editable-rows.swift` toggles from 69 ms to **50.3 ms** vs. 68.7 ms for `swiftc -O`.)*

#### empty

|  | engine | swiftc -O | AppKit | web vanilla | web React | engine / swiftc | engine / AppKit | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 127.9 (spread 205%) | 87.0 (spread 63%) | 86.3 (spread 68%) | 452.7 (spread 91%) | 419.6 (spread 28%) | 1.47 | 1.48 | 0.28 | 0.30 |
| First frame in a running process, ms | 47.5 (spread 308%) | 21.7 (spread 27%) | 21.6 (spread 75%) | 319.1 (spread 127%) | 299.8 (spread 35%) | 2.19 | 2.20 | 0.15 | 0.16 |
| Warm first frame (second instance), ms | 15.1 (spread 30%) | 10.3 (spread 135%) | 6.1 (spread 115%) | 89.5 (spread 16%) | 81.6 (spread 35%) | 1.47 | 2.47 | 0.17 | 0.19 |
| Press to frame, median of all steps of all runs, ms | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Press to frame, worst step of all runs, ms | n/a | n/a | n/a | n/a | n/a |  |  |  |  |
| Longest host main-thread stall, ms | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Longest page event-loop gap, ms | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 11.8 | 9.9 | 8.3 | 63.4 | 66.3 | 1.19 | 1.43 | 0.19 | 0.18 |
| Footprint after steps, MB | 11.8 | 9.9 | 8.3 | 63.3 | 66.3 | 1.19 | 1.43 | 0.19 | 0.18 |
| Peak footprint by the end of the steps, MB | 11.8 | 10.0 | 8.3 | 64.1 | 67.6 | 1.19 | 1.43 | 0.18 | 0.18 |
| CPU time, launch to first frame, ms | 66.1 (spread 190%) | 45.0 (spread 56%) | 39.6 (spread 26%) | 403.2 (spread 69%) | 382.0 | 1.47 | 1.67 | 0.16 | 0.17 |
| CPU time during the steps, ms | 0.0 (spread 19%) | 0.0 | 0.0 | 5.9 (spread 92%) | 7.5 (spread 89%) | 1.07 | 0.97 | 0.01 | 0.00 |

#### ui-animated-toggle

|  | engine | swiftc -O | AppKit | web vanilla | web React | engine / swiftc | engine / AppKit | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 123.4 (spread 25%) | 102.8 | 147.1 | 384.3 | 372.9 | 1.20 | 0.84 | 0.32 | 0.33 |
| First frame in a running process, ms | 54.6 (spread 42%) | 42.6 | 88.2 | 278.2 | 272.7 | 1.28 | 0.62 | 0.20 | 0.20 |
| Warm first frame (second instance), ms | 43.2 | 34.7 (spread 49%) | 80.9 | 93.8 | 92.7 | 1.25 | 0.53 | 0.46 | 0.47 |
| Press to frame, median of all steps of all runs, ms | 25.3 | 21.9 | 22.9 | 8.6 | 15.1 | 1.15 | 1.10 | 2.93 | 1.67 |
| Press to frame, worst step of all runs, ms | 28.2 | 23.2 | 35.8 | 25.7 | 28.1 |  |  |  |  |
| Longest host main-thread stall, ms | 15.7 | 19.9 | 31.7 | 1.4 (spread 139%) | 1.4 (spread 37%) | 0.79 | 0.50 | 11.15 | 11.02 |
| Longest page event-loop gap, ms | n/a | n/a | n/a | 6.0 (spread 33%) | 10.0 (spread 50%) | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 21.3 | 17.8 | 26.1 | 80.0 | 87.8 | 1.20 | 0.82 | 0.27 | 0.24 |
| Footprint after steps, MB | 25.5 | 21.3 | 28.8 | 99.3 | 111.7 | 1.20 | 0.89 | 0.26 | 0.23 |
| Peak footprint by the end of the steps, MB | 25.5 | 21.3 | 29.0 | 99.6 | 112.3 | 1.20 | 0.88 | 0.26 | 0.23 |
| CPU time, launch to first frame, ms | 87.3 | 67.8 | 129.7 | 389.6 | 405.2 | 1.29 | 0.67 | 0.22 | 0.22 |
| CPU time during the steps, ms | 83.8 | 68.0 | 77.8 | 83.9 (spread 35%) | 113.0 (spread 25%) | 1.23 | 1.08 | 1.00 | 0.74 |

Press to frame per step for ui-animated-toggle, ms:

| Step | engine median / worst | swiftc -O median / worst | AppKit median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|---|
| 0 | 25.7 / 26.3 | 22.1 / 22.7 | 34.8 / 35.8 | 24.7 (spread 59%) / 25.7 | 24.4 (spread 53%) / 28.1 | 6 (spread 50%) | 10 (spread 50%) |
| 1 | 17.0 (spread 41%) / 23.4 | 13.3 / 13.8 | 21.1 / 22.2 | 5.1 (spread 308%) / 19.5 | 8.1 (spread 184%) / 19.5 | 2 (spread 50%) | 4 (spread 75%) |
| 2 | 25.6 (spread 19%) / 28.2 | 22.6 / 23.2 | 22.9 / 23.3 | 7.5 (spread 32%) / 8.7 | 7.4 (spread 171%) / 19.2 | 2 (spread 50%) | 3 (spread 33%) |

#### ui-dashboard

|  | engine | swiftc -O | AppKit | web vanilla | web React | engine / swiftc | engine / AppKit | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 348.1 (spread 51%) | 315.5 | n/a | 451.6 (spread 138%) | 450.0 | 1.10 | n/a | 0.77 | 0.77 |
| First frame in a running process, ms | 259.2 (spread 60%) | 243.3 | n/a | 322.2 (spread 165%) | 317.2 | 1.07 | n/a | 0.80 | 0.82 |
| Warm first frame (second instance), ms | 196.9 | 192.7 | n/a | 90.4 (spread 19%) | 98.7 | 1.02 | n/a | 2.18 | 1.99 |
| Press to frame, median of all steps of all runs, ms | 24.9 | 18.0 | n/a | 15.9 | 14.8 | 1.38 | n/a | 1.57 | 1.68 |
| Press to frame, worst step of all runs, ms | 67.0 | 60.5 | n/a | 79.7 | 22.8 |  |  |  |  |
| Longest host main-thread stall, ms | 23.6 (spread 50%) | 27.8 (spread 20%) | n/a | 3.5 (spread 136%) | 3.0 (spread 107%) | 0.85 | n/a | 6.73 | 7.98 |
| Longest page event-loop gap, ms | n/a | n/a | n/a | 15.0 (spread 433%) | 18.0 (spread 50%) | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 73.1 | 67.5 | n/a | 86.0 | 100.3 | 1.08 | n/a | 0.85 | 0.73 |
| Footprint after steps, MB | 63.8 | 58.2 | n/a | 116.6 | 134.2 (spread 15%) | 1.10 | n/a | 0.55 | 0.48 |
| Peak footprint by the end of the steps, MB | 77.6 | 71.8 | n/a | 117.1 | 134.9 (spread 16%) | 1.08 | n/a | 0.66 | 0.58 |
| CPU time, launch to first frame, ms | 325.9 (spread 30%) | 292.8 | n/a | 426.4 (spread 98%) | 456.1 | 1.11 | n/a | 0.76 | 0.71 |
| CPU time during the steps, ms | 256.9 | 230.6 | n/a | 133.5 (spread 69%) | 178.9 | 1.11 | n/a | 1.92 | 1.44 |

Press to frame per step for ui-dashboard, ms:

| Step | engine median / worst | swiftc -O median / worst | AppKit median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|---|
| 0 | 25.1 (spread 38%) / 32.7 | 33.0 / 33.8 | n/a | 17.6 (spread 45%) / 18.3 | 15.1 (spread 34%) / 18.2 | 3 (spread 200%) | 7 (spread 57%) |
| 1 | 25.3 (spread 23%) / 26.4 | 10.6 / 11.7 | n/a | 16.4 (spread 400%) / 79.7 | 18.9 (spread 40%) / 22.8 | 15 (spread 433%) | 17 (spread 53%) |
| 2 | 17.9 (spread 34%) / 22.8 | 16.6 (spread 27%) / 20.5 | n/a | 16.9 (spread 98%) / 18.2 | 14.0 (spread 64%) / 17.3 | 1 (spread 100%) | 2 (spread 250%) |
| 3 | 17.0 / 17.7 | 17.5 (spread 36%) / 21.5 | n/a | 7.2 (spread 91%) / 8.1 | 7.2 (spread 82%) / 8.6 | 0 | 1 (spread 100%) |
| 4 | 47.6 (spread 55%) / 67.0 | 42.4 (spread 47%) / 60.5 | n/a | 19.6 (spread 109%) / 34.1 | 18.5 (spread 53%) / 22.7 | 4 (spread 150%) | 5 (spread 80%) |

#### ui-editable-rows

|  | engine | swiftc -O | AppKit | web vanilla | web React | engine / swiftc | engine / AppKit | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 242.0 (spread 22%) | 205.1 | 150.2 | 391.1 | 362.7 | 1.18 | 1.61 | 0.62 | 0.67 |
| First frame in a running process, ms | 171.3 (spread 22%) | 142.3 | 89.1 (spread 15%) | 287.2 | 257.7 | 1.20 | 1.92 | 0.60 | 0.66 |
| Warm first frame (second instance), ms | 140.5 | 135.6 | 81.3 | 113.4 (spread 42%) | 112.8 (spread 43%) | 1.04 | 1.73 | 1.24 | 1.25 |
| Press to frame, median of all steps of all runs, ms | 63.6 | 72.4 | 7.8 | 6.7 | 7.0 | 0.88 | 8.15 | 9.45 | 9.11 |
| Press to frame, worst step of all runs, ms | 76.1 | 78.3 | 24.9 | 31.5 | 25.3 |  |  |  |  |
| Longest host main-thread stall, ms | 70.1 | 72.6 | 17.3 (spread 44%) | 1.8 (spread 98%) | 1.5 (spread 20%) | 0.97 | 4.05 | 39.27 | 46.95 |
| Longest page event-loop gap, ms | n/a | n/a | n/a | 2.0 (spread 50%) | 9.0 (spread 67%) | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 34.9 | 32.2 | 17.9 | 74.3 | 83.8 | 1.08 | 1.95 | 0.47 | 0.42 |
| Footprint after steps, MB | 37.0 | 33.9 | 19.1 | 87.4 | 106.9 | 1.09 | 1.94 | 0.42 | 0.35 |
| Peak footprint by the end of the steps, MB | 37.0 | 33.9 | 19.1 | 87.8 | 107.6 | 1.09 | 1.94 | 0.42 | 0.34 |
| CPU time, launch to first frame, ms | 200.2 | 170.2 | 121.7 | 397.9 | 418.2 | 1.18 | 1.65 | 0.50 | 0.48 |
| CPU time during the steps, ms | 278.7 | 305.2 | 29.7 | 88.5 (spread 41%) | 147.4 (spread 34%) | 0.91 | 9.37 | 3.15 | 1.89 |

Press to frame per step for ui-editable-rows, ms:

| Step | engine median / worst | swiftc -O median / worst | AppKit median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|---|
| 0 | 75.6 / 76.1 | 76.1 / 78.3 | 19.9 (spread 39%) / 24.9 | 23.5 (spread 86%) / 31.5 | 22.8 (spread 32%) / 25.3 | 2 (spread 50%) | 9 (spread 67%) |
| 1 | 51.0 / 51.6 | 69.9 / 75.7 | 7.3 / 7.6 | 6.3 (spread 253%) / 20.0 | 6.2 (spread 221%) / 17.5 | 1 (spread 400%) | 3 (spread 100%) |
| 2 | 74.5 / 75.6 | 75.2 / 77.7 | 8.6 / 9.0 | 6.7 (spread 155%) / 14.1 | 6.8 (spread 66%) / 8.5 | 1 (spread 100%) | 2 (spread 200%) |
| 3 | 52.0 / 54.5 | 69.9 / 71.6 | 6.1 / 6.2 | 5.6 (spread 289%) / 19.0 | 6.3 (spread 270%) / 21.9 | 1 (spread 200%) | 2 (spread 100%) |

#### ui-lazy-toggle-rows-10000

|  | engine | swiftc -O | AppKit | web vanilla | web React | engine / swiftc | engine / AppKit | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 158.2 (spread 78%) | 134.8 (spread 38%) | 157.4 | 581.1 (spread 72%) | 660.6 | 1.17 | 1.01 | 0.27 | 0.24 |
| First frame in a running process, ms | 85.6 (spread 113%) | 71.0 (spread 65%) | 94.9 (spread 20%) | 483.2 (spread 80%) | 556.9 | 1.21 | 0.90 | 0.18 | 0.15 |
| Warm first frame (second instance), ms | 69.6 | 63.4 (spread 17%) | 88.0 | 304.2 | 395.4 | 1.10 | 0.79 | 0.23 | 0.18 |
| Press to frame, median of all steps of all runs, ms | 6.5 | 7.5 | 6.6 | 21.9 | 41.0 | 0.87 | 1.00 | 0.30 | 0.16 |
| Press to frame, worst step of all runs, ms | 10.7 | 12.0 | 15.4 | 34.5 | 59.4 |  |  |  |  |
| Longest host main-thread stall, ms | 6.8 (spread 35%) | 5.0 (spread 34%) | 11.5 (spread 20%) | 1.6 (spread 34%) | 1.6 (spread 47%) | 1.37 | 0.59 | 4.38 | 4.31 |
| Longest page event-loop gap, ms | n/a | n/a | n/a | 24.0 (spread 46%) | 52.0 | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 26.4 | 23.3 | 19.1 | 205.6 | 278.7 | 1.14 | 1.39 | 0.13 | 0.09 |
| Footprint after steps, MB | 27.0 | 23.8 | 19.6 | 209.5 | 360.3 | 1.14 | 1.38 | 0.13 | 0.08 |
| Peak footprint by the end of the steps, MB | 27.1 | 23.8 | 19.6 | 214.0 | 361.0 | 1.14 | 1.38 | 0.13 | 0.07 |
| CPU time, launch to first frame, ms | 118.4 (spread 45%) | 95.7 (spread 28%) | 132.0 (spread 57%) | 619.1 (spread 54%) | 875.6 | 1.24 | 0.90 | 0.19 | 0.14 |
| CPU time during the steps, ms | 45.1 | 36.2 (spread 18%) | 17.0 (spread 17%) | 104.6 (spread 24%) | 412.8 | 1.25 | 2.66 | 0.43 | 0.11 |

Press to frame per step for ui-lazy-toggle-rows-10000, ms:

| Step | engine median / worst | swiftc -O median / worst | AppKit median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|---|
| 0 | 6.1 / 6.3 | 7.2 / 7.8 | 14.0 (spread 16%) / 15.4 | 22.4 (spread 19%) / 24.8 | 57.3 / 59.4 | 2 (spread 150%) | 52 |
| 1 | 9.9 (spread 21%) / 10.7 | 7.8 (spread 58%) / 12.0 | 6.6 (spread 42%) / 9.2 | 31.1 (spread 50%) / 34.5 | 41.0 / 45.3 | 24 (spread 46%) | 27 (spread 19%) |
| 2 | 6.5 (spread 22%) / 7.4 | 6.2 (spread 58%) / 9.0 | 4.7 / 4.9 | 11.3 (spread 115%) / 18.3 | 22.0 (spread 27%) / 27.1 | 0 | 21 |

#### ui-list-rows-1000

|  | engine | swiftc -O | AppKit | web vanilla | web React | engine / swiftc | engine / AppKit | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 166.3 (spread 23%) | 119.6 | 113.5 (spread 15%) | 374.7 | 401.4 | 1.39 | 1.46 | 0.44 | 0.41 |
| First frame in a running process, ms | 94.2 (spread 25%) | 59.4 | 53.2 | 274.7 | 297.3 | 1.59 | 1.77 | 0.34 | 0.32 |
| Warm first frame (second instance), ms | 59.9 (spread 28%) | 52.9 | 46.0 (spread 16%) | 96.8 (spread 22%) | 111.1 (spread 20%) | 1.13 | 1.30 | 0.62 | 0.54 |
| Press to frame, median of all steps of all runs, ms | 12.5 | 13.0 | 8.9 | 6.6 | 7.4 | 0.97 | 1.40 | 1.89 | 1.70 |
| Press to frame, worst step of all runs, ms | 41.0 | 34.9 | 16.8 | 26.9 | 25.0 |  |  |  |  |
| Longest host main-thread stall, ms | 32.4 (spread 20%) | 29.7 | 10.5 (spread 35%) | 1.5 (spread 161%) | 1.6 (spread 38%) | 1.09 | 3.07 | 22.17 | 20.06 |
| Longest page event-loop gap, ms | n/a | n/a | n/a | 3.0 (spread 33%) | 11.0 (spread 45%) | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 22.3 | 19.1 | 15.8 | 78.4 | 96.7 | 1.16 | 1.41 | 0.28 | 0.23 |
| Footprint after steps, MB | 27.3 | 21.8 | 16.4 | 98.2 (spread 16%) | 122.2 | 1.25 | 1.66 | 0.28 | 0.22 |
| Peak footprint by the end of the steps, MB | 27.3 | 22.3 | 16.9 | 99.1 | 123.0 | 1.22 | 1.62 | 0.28 | 0.22 |
| CPU time, launch to first frame, ms | 119.2 | 88.0 | 90.1 | 402.5 | 432.6 | 1.35 | 1.32 | 0.30 | 0.28 |
| CPU time during the steps, ms | 91.4 | 81.4 | 25.5 | 99.5 (spread 20%) | 151.5 (spread 25%) | 1.12 | 3.58 | 0.92 | 0.60 |

Press to frame per step for ui-list-rows-1000, ms:

| Step | engine median / worst | swiftc -O median / worst | AppKit median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|---|
| 0 | 11.2 / 11.9 | 10.2 / 11.2 | 13.2 (spread 28%) / 16.8 | 23.9 (spread 24%) / 26.9 | 21.9 (spread 51%) / 25.0 | 2 (spread 200%) | 10 (spread 50%) |
| 1 | 14.7 (spread 17%) / 15.7 | 13.7 / 14.1 | 7.6 / 8.0 | 6.6 (spread 250%) / 20.8 | 8.4 (spread 23%) / 9.2 | 2 (spread 50%) | 5 (spread 20%) |
| 2 | 36.5 (spread 18%) / 41.0 | 33.2 / 34.9 | 10.2 / 10.5 | 7.1 (spread 42%) / 7.5 | 5.4 (spread 48%) / 5.7 | 1 (spread 100%) | 2 (spread 50%) |
| 3 | 7.0 (spread 45%) / 9.3 | 7.4 (spread 95%) / 13.5 | 4.6 / 4.8 | 5.5 (spread 46%) / 6.3 | 6.1 (spread 52%) / 7.5 | 1 | 3 (spread 33%) |

#### ui-rows

|  | engine | swiftc -O | AppKit | web vanilla | web React | engine / swiftc | engine / AppKit | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 559.7 (spread 31%) | 435.4 (spread 98%) | 741.5 | 457.1 (spread 309%) | 453.9 (spread 25%) | 1.29 | 0.75 | 1.22 | 1.23 |
| First frame in a running process, ms | 466.2 (spread 33%) | 369.2 (spread 88%) | 667.6 | 327.5 (spread 423%) | 326.3 (spread 16%) | 1.26 | 0.70 | 1.42 | 1.43 |
| Warm first frame (second instance), ms | 396.3 (spread 17%) | 346.2 (spread 23%) | 612.5 | 104.0 (spread 30%) | 97.2 (spread 41%) | 1.14 | 0.65 | 3.81 | 4.08 |
| Press to frame, median of all steps of all runs, ms | 75.1 | 53.9 | 19.7 | 12.3 | 16.7 | 1.39 | 3.80 | 6.08 | 4.49 |
| Press to frame, worst step of all runs, ms | 103.1 | 99.2 | 176.0 | 30.9 | 33.0 |  |  |  |  |
| Longest host main-thread stall, ms | 82.7 (spread 20%) | 74.7 (spread 31%) | 167.9 | 1.5 (spread 206%) | 1.3 (spread 136%) | 1.11 | 0.49 | 56.96 | 64.36 |
| Longest page event-loop gap, ms | n/a | n/a | n/a | 2.0 (spread 200%) | 8.0 (spread 112%) | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 101.0 | 94.0 | 107.9 | 147.8 | 164.2 | 1.07 | 0.94 | 0.68 | 0.62 |
| Footprint after steps, MB | 105.2 | 97.8 | 113.2 | 156.2 | 180.7 | 1.08 | 0.93 | 0.67 | 0.58 |
| Peak footprint by the end of the steps, MB | 105.2 | 97.8 | 113.2 | 156.8 | 181.5 | 1.08 | 0.93 | 0.67 | 0.58 |
| CPU time, launch to first frame, ms | 490.9 (spread 19%) | 416.4 (spread 60%) | 779.6 | 435.7 (spread 93%) | 468.8 (spread 22%) | 1.18 | 0.63 | 1.13 | 1.05 |
| CPU time during the steps, ms | 443.6 | 374.0 (spread 42%) | 217.2 | 88.3 (spread 77%) | 160.9 (spread 38%) | 1.19 | 2.04 | 5.03 | 2.76 |

Press to frame per step for ui-rows, ms:

| Step | engine median / worst | swiftc -O median / worst | AppKit median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|---|
| 0 | 90.4 (spread 25%) / 103.1 | 78.5 (spread 30%) / 94.5 | 171.0 / 176.0 | 12.4 (spread 110%) / 23.0 | 16.7 (spread 71%) / 26.3 | 1 (spread 400%) | 9 (spread 100%) |
| 1 | 75.1 (spread 18%) / 80.6 | 53.9 (spread 93%) / 99.2 | 19.7 (spread 41%) / 26.4 | 20.0 (spread 93%) / 30.9 | 25.2 (spread 62%) / 33.0 | 5 (spread 100%) | 12 (spread 42%) |
| 2 | 53.3 (spread 18%) / 59.6 | 31.3 (spread 27%) / 37.9 | 6.5 (spread 22%) / 7.4 | 7.6 (spread 18%) / 8.3 | 7.3 (spread 24%) / 8.3 | 1 (spread 100%) | 1 |

#### ui-settings-form

|  | engine | swiftc -O | AppKit | web vanilla | web React | engine / swiftc | engine / AppKit | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 195.6 (spread 82%) | 157.8 (spread 20%) | 286.5 | 392.4 (spread 642%) | 392.8 | 1.24 | 0.68 | 0.50 | 0.50 |
| First frame in a running process, ms | 131.6 (spread 104%) | 99.0 (spread 15%) | 223.0 | 284.6 (spread 826%) | 278.2 (spread 17%) | 1.33 | 0.59 | 0.46 | 0.47 |
| Warm first frame (second instance), ms | 87.2 (spread 16%) | 79.2 | 200.6 (spread 21%) | 97.6 (spread 47%) | 102.7 (spread 17%) | 1.10 | 0.43 | 0.89 | 0.85 |
| Press to frame, median of all steps of all runs, ms | 13.1 | 12.5 | 12.7 | 7.5 | 7.8 | 1.05 | 1.03 | 1.74 | 1.68 |
| Press to frame, worst step of all runs, ms | 39.0 | 45.5 | 37.5 | 31.4 | 26.8 |  |  |  |  |
| Longest host main-thread stall, ms | 16.2 (spread 51%) | 16.4 (spread 102%) | 24.3 (spread 46%) | 1.3 (spread 99%) | 1.3 (spread 126%) | 0.99 | 0.67 | 12.25 | 12.27 |
| Longest page event-loop gap, ms | n/a | n/a | n/a | 2.0 (spread 200%) | 4.0 (spread 50%) | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 34.9 | 31.7 | 36.7 | 87.0 | 95.3 | 1.10 | 0.95 | 0.40 | 0.37 |
| Footprint after steps, MB | 39.5 | 36.3 | 38.5 | 106.0 | 121.0 | 1.09 | 1.02 | 0.37 | 0.33 |
| Peak footprint by the end of the steps, MB | 39.5 | 36.3 | 38.5 | 106.5 | 121.8 | 1.09 | 1.03 | 0.37 | 0.32 |
| CPU time, launch to first frame, ms | 159.0 (spread 50%) | 130.3 | 280.9 | 402.6 (spread 171%) | 422.9 | 1.22 | 0.57 | 0.39 | 0.38 |
| CPU time during the steps, ms | 150.0 (spread 16%) | 137.5 | 50.7 | 99.7 (spread 63%) | 132.3 (spread 19%) | 1.09 | 2.96 | 1.50 | 1.13 |

Press to frame per step for ui-settings-form, ms:

| Step | engine median / worst | swiftc -O median / worst | AppKit median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|---|
| 0 | 36.8 (spread 51%) / 39.0 | 36.3 (spread 28%) / 45.5 | 27.9 (spread 41%) / 37.5 | 22.8 (spread 90%) / 31.4 | 21.3 (spread 43%) / 26.8 | 3 (spread 133%) | 7 (spread 43%) |
| 1 | 9.3 (spread 20%) / 10.5 | 11.5 (spread 46%) / 14.0 | 13.5 (spread 59%) / 19.9 | 6.1 (spread 102%) / 7.5 | 7.3 (spread 34%) / 8.0 | 1 (spread 100%) | 1 (spread 100%) |
| 2 | 14.6 (spread 17%) / 16.5 | 12.7 / 13.2 | 11.4 (spread 52%) / 13.5 | 7.6 (spread 86%) / 10.5 | 6.4 (spread 55%) / 8.4 | 0 | 1 (spread 200%) |
| 3 | 9.5 (spread 33%) / 12.0 | 8.9 (spread 30%) / 11.2 | 6.7 / 7.2 | 7.2 (spread 76%) / 11.3 | 7.9 (spread 31%) / 9.0 | 1 (spread 100%) | 1 (spread 100%) |

#### view-tree

|  | engine | swiftc -O | AppKit | web vanilla | web React | engine / swiftc | engine / AppKit | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 1874.8 (spread 19%) | 1748.7 (spread 15%) | 5726.2 (spread 19%) | 456.0 (spread 106%) | 451.6 (spread 18%) | 1.07 | 0.33 | 4.11 | 4.15 |
| First frame in a running process, ms | 1798.9 (spread 19%) | 1687.4 (spread 17%) | 5666.2 (spread 16%) | 346.9 (spread 128%) | 344.3 (spread 21%) | 1.07 | 0.32 | 5.19 | 5.22 |
| Warm first frame (second instance), ms | 1834.5 | 1700.2 | 5861.4 | 159.1 (spread 17%) | 172.5 (spread 16%) | 1.08 | 0.31 | 11.53 | 10.63 |
| Press to frame, median of all steps of all runs, ms | 127.0 | 116.8 | 9.9 | 7.7 | 23.6 | 1.09 | 12.78 | 16.55 | 5.39 |
| Press to frame, worst step of all runs, ms | 137.2 | 131.6 | 25.1 | 25.9 | 33.3 |  |  |  |  |
| Longest host main-thread stall, ms | 84.3 | 93.0 | 12.9 (spread 81%) | 1.4 (spread 34%) | 1.6 (spread 37%) | 0.91 | 6.51 | 60.49 | 53.06 |
| Longest page event-loop gap, ms | n/a | n/a | n/a | 2.0 (spread 150%) | 13.0 (spread 31%) | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 446.8 | 418.4 | 614.1 | 396.6 | 414.3 | 1.07 | 0.73 | 1.13 | 1.08 |
| Footprint after steps, MB | 449.7 | 419.3 | 614.5 | 397.8 | 419.3 | 1.07 | 0.73 | 1.13 | 1.07 |
| Peak footprint by the end of the steps, MB | 454.3 | 426.0 | 621.6 | 429.1 | 448.0 | 1.07 | 0.73 | 1.06 | 1.01 |
| CPU time, launch to first frame, ms | 1951.7 (spread 17%) | 1842.7 | 5891.7 (spread 16%) | 606.4 (spread 65%) | 648.9 | 1.06 | 0.33 | 3.22 | 3.01 |
| CPU time during the steps, ms | 631.5 | 609.5 | 25.9 (spread 20%) | 59.6 (spread 61%) | 112.7 (spread 16%) | 1.04 | 24.35 | 10.60 | 5.60 |

Press to frame per step for view-tree, ms:

| Step | engine median / worst | swiftc -O median / worst | AppKit median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|---|
| 0 | 127.5 / 129.6 | 116.2 / 124.4 | 15.4 (spread 68%) / 25.1 | 22.0 (spread 78%) / 25.9 | 25.5 (spread 34%) / 33.3 | 2 (spread 200%) | 13 (spread 23%) |
| 1 | 124.2 / 137.2 | 118.8 / 131.6 | 4.8 (spread 16%) / 5.2 | 6.0 (spread 37%) / 6.7 | 8.5 (spread 179%) / 22.6 | 1 (spread 100%) | 5 (spread 20%) |

#### Cold start split, medians in ms

| Program | engine: to main | app init | compile | build | hosting setup | draw | swiftc: to main | hosting setup | draw | AppKit: to main | view setup | draw | vanilla: to main | web view init | load to paint | React: load to paint |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| empty | 16.7 (spread 83%) | 62.5 (spread 162%) | 19.05 (spread 201%) | 0.56 (spread 160%) | 26.3 (spread 376%) | 1.6 (spread 548%) | 7.0 (spread 19%) | 20.5 (spread 17%) | 1.2 (spread 192%) | 6.2 (spread 27%) | 21.2 (spread 76%) | 0.3 (spread 38%) | 7.2 (spread 195%) | 36.0 (spread 312%) | 282.8 (spread 104%) | 269.4 (spread 37%) |
| ui-animated-toggle | 11.7 (spread 42%) | 53.4 | 3.78 (spread 504%) | 0.40 (spread 139%) | 46.1 | 4.4 | 6.0 (spread 19%) | 38.5 | 4.1 | 4.9 (spread 15%) | 87.8 | 0.4 | 5.1 (spread 21%) | 29.6 (spread 32%) | 248.4 | 243.4 |
| ui-dashboard | 15.6 (spread 76%) | 70.0 (spread 39%) | 6.75 (spread 282%) | 0.91 (spread 71%) | 215.6 (spread 58%) | 36.2 (spread 32%) | 9.2 (spread 25%) | 207.9 | 34.5 | n/a | n/a | n/a | 6.4 (spread 47%) | 41.5 (spread 342%) | 276.6 (spread 142%) | 276.9 |
| ui-editable-rows | 14.9 (spread 21%) | 54.0 (spread 30%) | 4.10 (spread 664%) | 0.67 (spread 107%) | 105.5 | 47.5 | 6.8 (spread 19%) | 95.9 | 46.4 | 5.7 (spread 25%) | 37.2 (spread 17%) | 51.9 (spread 20%) | 5.3 (spread 42%) | 31.7 | 256.2 | 227.4 |
| ui-lazy-toggle-rows-10000 | 13.8 (spread 52%) | 52.9 (spread 36%) | 4.45 (spread 395%) | 0.24 (spread 763%) | 73.7 (spread 104%) | 6.5 (spread 83%) | 6.3 (spread 27%) | 65.0 (spread 66%) | 6.0 (spread 56%) | 5.6 (spread 55%) | 36.3 (spread 46%) | 57.0 | 5.6 (spread 19%) | 29.8 (spread 214%) | 453.7 (spread 72%) | 527.3 |
| ui-list-rows-1000 | 14.9 | 53.8 (spread 19%) | 21.06 (spread 82%) | 0.81 (spread 72%) | 48.2 | 24.0 | 6.4 (spread 19%) | 38.2 | 21.2 | 5.7 (spread 66%) | 37.1 | 16.1 | 5.0 (spread 25%) | 29.9 | 244.1 | 262.2 |
| ui-rows | 17.0 (spread 107%) | 60.5 (spread 44%) | 21.34 (spread 243%) | 1.51 (spread 103%) | 312.6 (spread 36%) | 118.1 (spread 25%) | 7.9 (spread 39%) | 267.3 (spread 109%) | 101.5 (spread 32%) | 6.5 (spread 40%) | 666.1 | 1.5 (spread 30%) | 6.6 (spread 20%) | 34.0 (spread 315%) | 293.9 (spread 451%) | 286.0 (spread 17%) |
| ui-settings-form | 15.0 (spread 74%) | 55.2 (spread 35%) | 22.56 (spread 81%) | 0.90 (spread 74%) | 94.1 (spread 114%) | 14.0 (spread 79%) | 7.0 (spread 17%) | 84.5 (spread 16%) | 14.4 (spread 24%) | 5.6 (spread 22%) | 221.2 | 1.8 | 5.5 (spread 53%) | 31.1 (spread 584%) | 249.4 (spread 870%) | 247.8 (spread 17%) |
| view-tree | 15.8 (spread 58%) | 55.2 (spread 49%) | 20.00 (spread 48%) | 3.00 (spread 42%) | 1294.5 (spread 25%) | 477.6 | 7.1 | 1212.1 (spread 17%) | 475.1 (spread 15%) | 5.9 (spread 112%) | 5664.3 (spread 16%) | 1.9 (spread 16%) | 5.9 (spread 23%) | 32.0 (spread 437%) | 317.7 (spread 97%) | 314.3 (spread 22%) |

#### Web footprint by process, medians in MB

| Program | variant | phase | Host | WebContent | GPU | Networking | sum |
|---|---|---|---|---|---|---|---|
| empty | web vanilla | first | 19.6 | 19.9 | 15.8 | 8.0 | 63.4 |
| empty | web vanilla | steps | 19.6 | 19.9 | 15.7 | 8.0 | 63.3 |
| empty | web React | first | 19.5 | 23.2 (spread 16%) | 15.8 | 8.0 | 66.3 |
| empty | web React | steps | 19.5 | 23.0 (spread 16%) | 15.8 | 8.0 | 66.3 |
| ui-animated-toggle | web vanilla | first | 19.6 | 34.2 | 18.3 | 7.8 | 80.0 |
| ui-animated-toggle | web vanilla | steps | 19.7 | 51.7 | 20.3 | 7.6 | 99.3 |
| ui-animated-toggle | web React | first | 19.5 | 42.0 | 18.2 | 8.1 | 87.8 |
| ui-animated-toggle | web React | steps | 19.7 | 64.1 | 20.3 | 7.9 | 111.7 |
| ui-dashboard | web vanilla | first | 19.6 | 38.7 | 19.8 | 8.0 | 86.0 |
| ui-dashboard | web vanilla | steps | 21.1 | 63.9 (spread 20%) | 23.4 | 7.7 | 116.6 |
| ui-dashboard | web React | first | 19.7 | 52.7 | 19.7 | 8.1 | 100.3 |
| ui-dashboard | web React | steps | 21.2 | 81.3 (spread 21%) | 24.0 (spread 19%) | 7.9 | 134.2 (spread 15%) |
| ui-editable-rows | web vanilla | first | 19.5 | 28.2 | 18.4 | 8.0 | 74.3 |
| ui-editable-rows | web vanilla | steps | 19.6 | 39.3 | 20.6 | 7.6 | 87.4 |
| ui-editable-rows | web React | first | 19.6 | 37.6 | 19.0 | 8.0 | 83.8 |
| ui-editable-rows | web React | steps | 19.8 | 57.9 | 21.5 | 7.7 | 106.9 |
| ui-lazy-toggle-rows-10000 | web vanilla | first | 19.4 | 159.6 | 18.6 | 7.7 | 205.6 |
| ui-lazy-toggle-rows-10000 | web vanilla | steps | 19.4 | 162.6 | 20.3 | 7.5 | 209.5 |
| ui-lazy-toggle-rows-10000 | web React | first | 19.8 | 232.8 | 18.5 | 7.7 | 278.7 |
| ui-lazy-toggle-rows-10000 | web React | steps | 19.7 | 312.5 | 20.3 | 7.7 | 360.3 |
| ui-list-rows-1000 | web vanilla | first | 19.5 | 32.8 | 18.1 | 8.0 | 78.4 |
| ui-list-rows-1000 | web vanilla | steps | 19.7 | 51.8 (spread 31%) | 19.2 | 7.6 | 98.2 (spread 16%) |
| ui-list-rows-1000 | web React | first | 19.6 | 51.2 | 18.2 | 7.9 | 96.7 |
| ui-list-rows-1000 | web React | steps | 19.8 | 75.1 (spread 21%) | 19.2 | 7.5 | 122.2 |
| ui-rows | web vanilla | first | 19.7 | 95.1 | 25.2 | 7.7 (spread 20%) | 147.8 |
| ui-rows | web vanilla | steps | 21.2 | 100.2 | 27.2 | 7.5 (spread 17%) | 156.2 |
| ui-rows | web React | first | 19.8 | 109.8 | 27.0 | 8.0 | 164.2 |
| ui-rows | web React | steps | 21.2 | 124.6 | 27.1 | 7.7 | 180.7 |
| ui-settings-form | web vanilla | first | 19.8 | 40.5 | 19.1 | 8.0 (spread 26%) | 87.0 |
| ui-settings-form | web vanilla | steps | 21.3 | 56.2 | 21.3 | 7.7 (spread 24%) | 106.0 |
| ui-settings-form | web React | first | 19.7 | 48.7 | 18.8 | 8.0 | 95.3 |
| ui-settings-form | web React | steps | 21.2 | 71.7 | 20.4 | 7.7 | 121.0 |
| view-tree | web vanilla | first | 21.8 | 318.8 | 48.2 (spread 17%) | 7.8 | 396.6 |
| view-tree | web vanilla | steps | 21.8 | 319.3 | 48.2 (spread 17%) | 7.5 | 397.8 |
| view-tree | web React | first | 21.8 | 336.1 | 48.3 | 7.9 | 414.3 |
| view-tree | web React | steps | 21.8 | 341.5 | 48.3 | 7.8 | 419.3 |

### Where the update time goes

The profiles in this section are those of 2026-11-28 at `d92b681c`; they were not taken again with the tables of 2026-12-01.

`Scripts/perf-baseline.sh profile` runs the step list once, then 200 more times in the same process (`paperplane perf --repeat 200`; the `swiftc -O` driver takes the count as its second argument), alternating typed text with an empty field, and attaches `xctrace record --template 'Time Profiler'` for 20 s once the repeats start. Only main-thread samples of the measured process count, at 1 ms; samples whose leaf is a kernel wait are idle and left out. Each busy sample goes to the first bucket in this order whose rule matches its stack: the harness's own `LiveSnapshot.fit()` before each click (outside the timed span); Swift Charts (any `Charts` frame); text (the frame nearest the leaf that belongs to a known framework is CoreText or UIFoundation); Core Animation commit and drawing (that nearest frame is QuartzCore, CoreGraphics, RenderBox or Metal; SwiftUI updates that run inside a CA commit handler count as SwiftUI, not here); the bridge's view bodies (`NodeView`, `renderView`, `ChildViews`, `InterpretedView`, `ProgramView` frames in `paperplane`); the `swiftc -O` program's own `body` getters; layout computation (SwiftUI `sizeThatFits`, `LayoutComputer`, `StackLayout`, placement and AppKit `NSISEngine` frames, which includes attribute updates that layout pulls lazily); the engine's `sharingUnchangedParts`; tree building in the VM (`makeView`, `takeViewResult`, `viewNode`, `viewArgument`); the VM running the action (`Machine.` and `Heap.` frames); publishing (`ProgramModel`, `ProgramSession`); SwiftUI and AttributeGraph update (any other SwiftUI, SwiftUICore or AttributeGraph frame); AppKit and the run loop; everything else. The last column leaves out the harness fit.

The `swiftc -O` build finds controls by the number each recorded control claimed when it appeared, not by position, so after the search filters the list, its `press(1)` finds no control; it skipped 10 of every 100 repeated steps (every other flag press), while the engine performed all of them.

#### engine-ui-dashboard

Main-thread samples at 1 ms: 6860, busy 6756, idle in the run loop 104.

| Bucket | Samples | % of busy | % of busy without the harness fit |
|---|---|---|---|
| SwiftUI and AttributeGraph update (AG, ViewGraph, AnyView, _ViewList, ForEach) | 2569 | 38.0 | 41.8 |
| Layout computation (SwiftUI sizeThatFits and placement, AppKit constraints) | 1731 | 25.6 | 28.1 |
| Harness: LiveSnapshot fit before each click (outside the timed span) | 605 | 9.0 |  |
| Core Animation commit and drawing | 480 | 7.1 | 7.8 |
| Text layout and drawing (CoreText) | 420 | 6.2 | 6.8 |
| AppKit event handling and run loop | 414 | 6.1 | 6.7 |
| Swift Charts | 172 | 2.5 | 2.8 |
| Engine: publishing (ProgramModel, ProgramSession) | 111 | 1.6 | 1.8 |
| Engine: building the tree in the VM (makeView, takeViewResult, viewNode) | 82 | 1.2 | 1.3 |
| Bridge view bodies (NodeView, renderView, ChildViews) | 78 | 1.2 | 1.3 |
| Engine: sharing unchanged subtrees | 51 | 0.8 | 0.8 |
| Engine: VM running the action (Machine.run, library calls) | 23 | 0.3 | 0.4 |
| Everything else | 20 | 0.3 | 0.3 |

#### engine-ui-rows

Main-thread samples at 1 ms: 12600, busy 12520, idle in the run loop 80.

| Bucket | Samples | % of busy | % of busy without the harness fit |
|---|---|---|---|
| Layout computation (SwiftUI sizeThatFits and placement, AppKit constraints) | 5571 | 44.5 | 47.2 |
| SwiftUI and AttributeGraph update (AG, ViewGraph, AnyView, _ViewList, ForEach) | 5168 | 41.3 | 43.7 |
| Harness: LiveSnapshot fit before each click (outside the timed span) | 705 | 5.6 |  |
| AppKit event handling and run loop | 349 | 2.8 | 3.0 |
| Core Animation commit and drawing | 304 | 2.4 | 2.6 |
| Text layout and drawing (CoreText) | 116 | 0.9 | 1.0 |
| Engine: publishing (ProgramModel, ProgramSession) | 108 | 0.9 | 0.9 |
| Engine: building the tree in the VM (makeView, takeViewResult, viewNode) | 95 | 0.8 | 0.8 |
| Engine: sharing unchanged subtrees | 59 | 0.5 | 0.5 |
| Engine: VM running the action (Machine.run, library calls) | 21 | 0.2 | 0.2 |
| Bridge view bodies (NodeView, renderView, ChildViews) | 16 | 0.1 | 0.1 |
| Everything else | 8 | 0.1 | 0.1 |

#### native-ui-dashboard

Main-thread samples at 1 ms: 6770, busy 6676, idle in the run loop 94.

| Bucket | Samples | % of busy | % of busy without the harness fit |
|---|---|---|---|
| SwiftUI and AttributeGraph update (AG, ViewGraph, AnyView, _ViewList, ForEach) | 2570 | 38.5 | 42.4 |
| Layout computation (SwiftUI sizeThatFits and placement, AppKit constraints) | 1866 | 28.0 | 30.8 |
| Harness: LiveSnapshot fit before each click (outside the timed span) | 616 | 9.2 |  |
| Core Animation commit and drawing | 505 | 7.6 | 8.3 |
| Text layout and drawing (CoreText) | 454 | 6.8 | 7.5 |
| AppKit event handling and run loop | 384 | 5.8 | 6.3 |
| Swift Charts | 208 | 3.1 | 3.4 |
| Program's own view bodies (swiftc build) | 69 | 1.0 | 1.1 |
| Everything else | 4 | 0.1 | 0.1 |

### Caveats

- The web press-to-frame ends after the next display refresh, while the SwiftUI sides end after a forced synchronous draw that waits for no refresh; the SwiftUI sides also wait for two quiet 1 ms ticks first. The Core Animation commit of that draw falls after the timed span on the SwiftUI sides. The page JS+layout column bounds the web from below.
- On the SwiftUI sides every control carries a `GeometryReader` frame reporter and an `AnyView` (the recording controls on the `swiftc -O` side, `decorateControl` on the engine side) so clicks can find them; the web pages locate controls with `getBoundingClientRect` between steps, outside the timed span.
- Windows fit the content (`LiveSnapshot` uses `fittingSize`), so `ui-rows`, `ui-animated-toggle` and `view-tree` are far taller than a screen and every row is drawn, on all sides; `view-tree` is 65,608 points tall, which dominates its memory on every side.
- `LiveSnapshot` turns animations off, so `ui-animated-toggle` draws its final state at once on the SwiftUI sides; the web pages have no transitions either.
- Differences between the implementations of each screen: SF Symbols become CSS shapes or text glyphs (Σ, ≡, ↑, ★) on the web, and the flag is a CSS shape; the Swift Charts bar and line charts are hand-drawn inline SVG with similar gridlines and labels, not Charts' layout or axis rules; Swift's `"\(double)"` text is matched with `toFixed(6)`; buttons, checkboxes and text fields are WebKit's native controls in the system font at 13 px, with approximated sizes and spacing.
- `ui-editable-rows` uses a `List`, which AppKit draws lazily; the vanilla page uses `content-visibility: auto` on its rows as the closest web equivalent, while the React page renders all rows plainly, as a typical generated app would. Row deletion (Delete key) and reordering (drag and drop) exist on the web pages but are not measured, as on the SwiftUI sides.
- The vanilla pages update only what changes (for example one class on the root of `ui-animated-toggle`, `hidden` for the dashboard chart, keyed row elements kept in a `Map`); the React pages re-render from the root on every state change with keyed lists and no memoization.
- The web cold start includes launching the WebContent, GPU and Networking processes for each host process, about 230 ms from load to first paint even for the empty page; a host that keeps one web view process alive pays this once, which the warm row shows.
- The engine's cold start includes loading the vendored SwiftSyntax frameworks and compiling the source.
- The web footprint sums four processes; the WebContent process is the one that grows with the page. A second WebContent process, prewarmed by WebKit, is alive during the warm instance.
- The first web run on a cold machine was much slower (a 90 ms flag press from the first use of a fallback font for a glyph, and a 1.7 s cold start); the two warm-up runs absorb that, and the flag glyph was replaced by a CSS shape.
- Spreads over 15% are frequent for single steps and warm frames, because single interactions take a few milliseconds to tens of milliseconds; the web steps vary most, because the end waits for the next 16.7 ms refresh.
- Not measured: energy; WindowServer's share of memory and CPU; presentation on screen (all windows are off screen); scrolling; and a web page in Safari rather than a `WKWebView`.

