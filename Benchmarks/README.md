# Benchmarks

Fixed programs for measuring the engine, so numbers can be compared between rounds. Numbers only mean something from a release build:

```sh
swift build -c release
.build/release/dui bench Benchmarks/compile-500-lines.swift
.build/release/dui bench Benchmarks/vm-loop-and-recursion.swift
.build/release/dui bench Benchmarks/vm-object-properties.swift
.build/release/dui bench Benchmarks/view-tree.swift
.build/release/dui bench Benchmarks/ui-rows.swift
.build/release/dui bench Benchmarks/ui-long-action.swift
.build/release/dui bench Benchmarks/ui-dashboard.swift
.build/release/dui bench Benchmarks/ui-settings-form.swift
.build/release/dui bench Benchmarks/ui-editable-rows.swift
.build/release/dui bench Benchmarks/ui-ring.swift
.build/release/dui bench Benchmarks/ui-animated-toggle.swift
.build/release/dui bench Benchmarks/vm-state-writes.swift
.build/release/dui bench Benchmarks/vm-animation-scopes.swift
```

After the compile median, `bench` prints the medians of its three stages in milliseconds: parse, which is SwiftSyntax plus the engine's depth and bracket checks, resolve, and emit, which lowers to bytecode. They add up to a little less than the compile median, because each compile runs on its own thread with a large stack. On the 500-line program parse is about half, resolve about 40% and emit under 10%.

For a program with `ContentView`, `bench` also reports the view median, which runs the program and builds its root view, and the rebuild median, which presses the first button of one live session and rebuilds the view.

It then shows the program in a real window off screen, as a host would, and reports UI numbers that include SwiftUI:

- **First frame median:** run the program, build the root view, and lay out and draw it the first time.
- **Press to frame median:** a real click on the first button, then the queued event, the sliced run, the rebuild, SwiftUI's update, and a forced draw.
- **Longest stall:** the longest time the main thread did not return to the run loop over those presses. A person sees this as a freeze.

A view-tree press takes far longer than the engine's rebuild, so most of a UI update is spent in SwiftUI and the bridge. Sharing unchanged subtrees between renders, and no longer publishing `isIdle`, took a view-tree press from 737 to 273 ms and its longest stall from 483 to 237 ms; `ui-rows` went from 208 to 127 ms. The view-tree first frame moved from 792 to 874 ms with no first-frame change in this round, which is within the UI noise. `swift test` also checks these programs against `swiftc` builds of the same source, as `Tests/ConformanceTests/README.md` describes.

Run each command five times and take the middle result, because one run is not reliable. Single compile runs moved about 15%, from 3.28 to 3.80 ms, and the middle of five runs about 9%, from 3.33 to 3.63 ms. VM time moved about 4%. Thresholds apply to the middle of five runs.

| Program | Measures | Baseline on an M1 Pro | Slower when above | Target |
|---|---|---|---|---|
| `compile-500-lines.swift` | Parse, resolve and compile | 2.89 ms compile | 15% | 10 ms |
| `vm-loop-and-recursion.swift` | VM speed: 100 million loop iterations plus `fib(35)` | 1,956 ms run | 5% | None yet |
| `vm-object-properties.swift` | Objects: 100 objects in an array, three property reads and up to three writes each, 100,000 times | 294 ms run | 5% | None yet |
| `view-tree.swift` | Building a deep, wide view tree with 2,048 buttons, and rebuilding it after a press | 3.16 ms view, 2.99 ms rebuild | 15% | 16 ms |
| `view-tree.swift`, UI | The same tree in a window: first frame, press to frame, longest stall | 550 ms, 142 ms, 109 ms | 50% | 16 ms stall |
| `ui-rows.swift` | 200 rows, each with a toggle and an `if`, under a button and a text field | 0.97 ms view, 0.86 ms rebuild | 15% | 16 ms |
| `ui-rows.swift`, UI | The same in a window | 117 ms, 91 ms, 87 ms | 50% | 16 ms stall |
| `ui-dashboard.swift` | A realistic screen: stat cards, a bar or line chart chosen by a `switch`, a search field filtering 120 transaction rows with state, and `if let` | 1.54 ms compile, 0.81 ms view, 0.79 ms rebuild | 15% | 10 ms compile, 16 ms |
| `ui-dashboard.swift`, UI | The same in a window | 32.0 ms, 27.4 ms, 22.3 ms | 50% | 16 ms stall |
| `ui-settings-form.swift` | A long settings form: 40 rows with a toggle that reveals a text field, a `switch` over the plan, `if let` | 0.86 ms compile, 0.23 ms view, 0.19 ms rebuild | 15% | 10 ms compile, 16 ms |
| `ui-settings-form.swift`, UI | The same in a window | 10.5 ms, 10.3 ms, 6.8 ms | 50% | 16 ms stall |
| `ui-editable-rows.swift` | 200 rows of a `ForEach($chores)` with toggles, `onDelete` and `onMove`, under a button that inserts a row | 0.51 ms compile, 0.67 ms view, 0.60 ms rebuild | 15% | 16 ms |
| `ui-editable-rows.swift`, UI | The same in a window | 48.3 ms, 83.3 ms, 83.8 ms | 50% | 16 ms stall |
| `ui-ring.swift`, UI | A custom `Shape` ring whose progress changes on each press, stroked with a `StrokeStyle` over a track, so every press runs `path(in:)` once in the VM during layout | 2.65 ms, 7.91 ms, 3.91 ms | 50% | 16 ms stall |
| `ui-animated-toggle.swift`, UI | 60 rows whose details appear with a transition; the button changes one value inside `withAnimation` and a counter outside it, so every press publishes two animation groups | 0.44 ms rebuild, 5.8 ms, 28.3 ms, 19.3 ms | 50% | 16 ms stall |
| `vm-state-writes.swift` | 5 million iterations each writing a `@State` `Int` and an `@Observable` property, timed as the rebuild after a press | 164 ms rebuild | 5% | None yet |
| `vm-animation-scopes.swift` | 10,000 empty `withAnimation { }` calls and one animated change, timed as the rebuild after a press | 2.89 ms rebuild | 15% | None yet |
| `ui-long-action.swift`, UI | A button whose action runs 3 million loop steps, sliced so the window stays responsive | 1.8 ms, 52 ms, 10 ms | 50% | 16 ms stall |

The two realistic screens show what a typical screen costs, while `view-tree.swift` is a stress test of a tree far larger than a real screen. Their first button cycles a period or plan, so every press that `bench` times changes the screen. Copies of both are interactive conformance programs, which check that the `swiftc` build clicks the same controls. Every baseline is the middle of five runs. UI numbers move more than engine numbers, because SwiftUI, the window server and other apps share the work, so their threshold is wider. `view-tree.swift` gained a counter button at the top, so its press changes state; its view baseline stayed within noise of 3.04 ms. `bench` waits 500 ms after closing each first-frame window, because closing a large tree frees SwiftUI state on the next run-loop turn, and that teardown counted as a 1.6 to 3 s stall in the first press. A result past its threshold is a suspected slowdown. Under heavy machine load, confirm it by building the old commit and alternating runs of both binaries, because load can move a number further than the threshold. When a round makes a real change to a number, update the baseline in the same commit and say why it moved.

`dui bench` does not report a program that traps, so a sudden speedup needs a check with `dui run` before you trust it. It also counts one line too many for a file ending in a newline.

`dui` used to record SDK 14.0, its deployment target, as the SDK it was built with, because SwiftPM links through `swiftc`, which gives clang no SDK. SwiftUI picks behavior by that version, so `dui` laid out as an app built for macOS 14 does: more layout passes per press, controls re-measured on every pass, and a first frame faster than a `swiftc` build's. A `swiftc` build linked the same way took as long as the engine. Recording the installed SDK, set by `macOSSDKVersion` in `Package.swift`, changed the UI numbers, as the middle of five runs alternated with the old binary on a busy machine: `view-tree.swift` from 865 to 560 ms first frame, 262 to 186 ms press and 241 to 103 ms stall; `ui-rows.swift` from 71 to 124 ms first frame and 146 to 102 ms press; `ui-settings-form.swift` from 14.2 to 11.5 ms press; `ui-dashboard.swift` from 14.8 to 32.0 ms first frame, with its press within noise. The first frames now match `swiftc` builds, which drew `view-tree.swift` in 495 ms and `ui-rows.swift` in 100 ms. Engine numbers did not change, because the binary differs only in that field.

Starting a button action's batch with `Task.immediate`, so a quick action finishes inside the click's run-loop turn, took `ui-settings-form.swift` from 12.9 to 10.3 ms press to frame, as the middle of five `dui bench` runs alternated with the previous binary. `dui time` with 21 presses gave 11.6 to 9.8 ms over seven runs for it, against 8.1 ms for the `swiftc -O` build, and 12.9 to 11.6 ms for 200 plain `Text` rows under a button, against 9.4 ms. `ui-dashboard.swift`, `ui-rows.swift` and `view-tree.swift` stayed within noise, because one extra SwiftUI update is small next to their layout.

`ProgramSession` counted the time a session sat idle as work, so the first batch after any pause rested at its first chance and SwiftUI drew a frame without its change. Restarting the count when the main thread got back to its run loop between batches took `view-tree.swift` from 179 to 142 ms press to frame and `ui-rows.swift` from 95 to 91 ms, as the middle of five `dui bench` runs alternated with the previous binary; `dui time` gave 172 to 134 ms and 83 to 76 ms, against 125 ms and 70 ms for `swiftc -O` builds. The view-tree stall moved from 103 to 109 ms, within noise, and the other programs did not move.

Slicing diagnostic text out of the source, where SwiftSyntax's `trimmedDescription` rebuilt each node, and checking tree depth on the raw tree took `compile-500-lines.swift` from 3.64 to 2.89 ms, `ui-dashboard.swift` from 1.90 to 1.54 ms and `ui-settings-form.swift` from 1.15 to 0.86 ms.

When this machine is busy, compare on another quiet Mac by building both commits there and alternating them. On an M4 Pro, giving actions stable ids moved `view-tree.swift` from 1.56 to 1.93 ms to build and from 1.48 to 1.80 ms to rebuild, while the VM and compile benchmarks stayed within 2%.

Keying list editing marks by row id, so a stale edit always names the row it meant, adds a second `ForEach` of mark nodes to an editable list. On `ui-editable-rows.swift`, added in that round, the middle of five `dui bench` runs alternated with the previous binary moved the view from 0.52 to 0.67 ms and the rebuild from 0.45 to 0.60 ms; press to frame stayed at 83 ms, because SwiftUI's update dominates.

Errors, tasks and failure positions, in the same round, left the other engine numbers within noise, as the middle of five runs alternated with the previous binary: VM 1905 to 1910 ms, compile-500-lines 3.11 to 3.18 ms, view-tree 2.73 to 2.79 ms view and 2.51 to 2.61 ms rebuild. The `suspend` case in the dispatch loop measured 1924 to 1963 ms on the VM benchmark in one session and 1905 to 1910 ms in a later one, so it is within the machine's noise.

Classes, in round 13, left the VM benchmark within noise against a release build of the round's base commit, as the middle of five runs alternated: 1928 to 1935 ms. `vm-object-properties.swift` was added in that round at 294 ms; a field of an object is read and written as its own slots, not by copying the object.

Flagging object storage per stored property, and bounds-checking binding paths, in round 14, measured against a release build of the previous commit as the middle of five runs alternated: VM 1915 to 1930 ms, `vm-object-properties.swift` 291 to 301 ms, about 3%, from testing a slot's bit in every box load and store instead of one flag, and `compile-500-lines.swift` 3.33 to 3.32 ms. Rerun in round 15 on the same machine, as one set, the middle of five runs of the build with the round 14 review fixes: VM 1933 ms, `vm-object-properties.swift` 303 ms, `compile-500-lines.swift` 3.50 ms, and alternated with the build before those fixes, compile 3.45 against 3.47 ms and `vm-object-properties.swift` 304 against 305 ms. The compile figures of round 14's report, 3.63 and 3.39 ms, were single noisy runs; this set replaces them.

Round 17 measured the start of the round, with the round 16 review fixes for URLComponents and parameter defaults, against a release build of round 16's base commit `a13f42c`, as the middle of five runs alternated: compile-500-lines 3.58 to 3.60 ms, VM 1967 to 2038 ms (3.6%, within the 5% threshold; `Machine.swift` did not change), `vm-object-properties.swift` 313 to 316 ms, view-tree 2.94 to 2.92 ms view and 543 to 545 ms first frame, 139 to 141 ms press and 112 to 112 ms stall, `ui-rows.swift` 118 to 115 ms first frame and 90 to 93 ms press, `ui-dashboard.swift` 2.08 to 2.06 ms compile and 22.2 to 22.1 ms press, `ui-settings-form.swift` 10.6 to 10.5 ms press, `ui-editable-rows.swift` 81 to 81 ms press, and `ui-long-action.swift` 52 to 53 ms press.

At the end of round 17, against the same `a13f42c` build, as the middle of five runs alternated: compile-500-lines 3.55 to 3.55 ms, VM 1975 to 1975 ms, `vm-object-properties.swift` 314 to 311 ms, `ui-dashboard.swift` 23.1 to 21.7 ms press and 22.3 to 22.2 ms stall, `ui-settings-form.swift` 9.6 to 10.6 ms press, view-tree 2.84 to 2.89 ms view and 138 to 138 ms press. A first measurement in the round showed `ui-dashboard.swift` at 30.8 ms press and 31.6 ms stall, because `ProgramView` built a new `openURL` action on every update, which changed the environment of every view; one action per `ProgramModel` brought it back.

Round 20 measured its last commit against a release build of round 19's `3dbe5bf`, as the middle of five runs alternated: compile-500-lines 3.63 to 3.63 ms, VM 2054 to 2018 ms, `vm-object-properties.swift` 322 to 319 ms, view-tree 3.01 to 2.93 ms view, 2.84 to 2.77 ms rebuild, 553 to 551 ms first frame, 144 to 144 ms press and 115 to 113 ms stall, `ui-rows.swift` 123 to 122 ms first frame and 97 to 96 ms press, `ui-dashboard.swift` 2.12 to 2.11 ms compile and 21.9 to 24.5 ms press, `ui-settings-form.swift` 14.8 to 12.8 ms press, `ui-editable-rows.swift` 0.52 to 0.56 ms compile and 84 to 83 ms press, and `ui-long-action.swift` 54 to 50 ms press. Every change is within its threshold; `Machine.swift` gained the form row count, outside the dispatch loop.

Round 24 measured its last code commit against a release build of round 23's `4013065`, as the middle of five runs alternated: compile-500-lines 3.44 to 3.38 ms, VM 1929 to 1932 ms, `vm-object-properties.swift` 305 to 305 ms, view-tree 2.79 to 2.82 ms view, 2.56 to 2.60 ms rebuild, 513 to 526 ms first frame, 133 to 135 ms press and 106 to 106 ms stall, `ui-rows.swift` 111 to 111 ms first frame and 86 to 87 ms press, `ui-dashboard.swift` 1.94 to 1.94 ms compile, 0.76 to 0.82 ms view and 22.3 to 21.7 ms press, `ui-settings-form.swift` 1.15 to 1.15 ms compile and 11.3 to 11.8 ms press, `ui-editable-rows.swift` 0.64 to 0.67 ms view and 82 to 82 ms press, and `ui-long-action.swift` 58 to 56 ms press. Every change is within its threshold. `Machine.swift` gained the `ContentUnavailableView` nesting count, outside the dispatch loop; alone it measured 1973 to 1941 ms on the VM benchmark.

Round 25 measured its last code commit against a release build of round 24's `116fb5f`, as the middle of five runs alternated: compile-500-lines 3.32 to 3.40 ms, VM 1903 to 1924 ms, `vm-object-properties.swift` 302 to 299 ms, view-tree 2.78 to 2.88 ms view, 2.59 to 2.67 ms rebuild, 506 to 506 ms first frame, 129 to 130 ms press and 105 to 105 ms stall, `ui-rows.swift` 102 to 103 ms first frame and 81 to 81 ms press, `ui-dashboard.swift` 1.86 to 1.89 ms compile, 0.76 to 0.78 ms view and 22.0 to 22.9 ms press, `ui-settings-form.swift` 1.11 to 1.13 ms compile and 11.5 to 11.4 ms press, `ui-editable-rows.swift` 0.65 to 0.66 ms view and 79 to 80 ms press, and `ui-long-action.swift` 59 to 57 ms press. Every change is within its threshold. `Machine.swift` gained the style nesting count, the path argument kind and the custom shape node, all outside the dispatch loop. `ui-ring.swift` was added in that round, at 2.65 ms first frame, 7.91 ms press to frame and 3.91 ms longest stall.

Round 26 measured its code against a release build of round 25's `2cfe38b`, as the middle of five runs alternated: compile-500-lines 3.34 to 3.33 ms, VM 1931 to 1941 ms, `vm-object-properties.swift` 298.7 to 298.7 ms, view-tree 2.93 to 2.78 ms view, 2.68 to 2.60 ms rebuild, 505 to 508 ms first frame, 129.5 to 130.8 ms press and 104.6 to 104.8 ms stall, `ui-rows.swift` 0.88 to 0.86 ms view, 103.9 to 102.9 ms first frame and 81.2 to 81.9 ms press, `ui-dashboard.swift` 1.96 to 1.90 ms compile, 0.80 to 0.76 ms view and 23.4 to 21.7 ms press, `ui-settings-form.swift` 11.2 to 11.6 ms press, `ui-editable-rows.swift` 0.66 to 0.65 ms view, 40.5 to 43.0 ms first frame and 79.8 to 81.0 ms press, `ui-long-action.swift` 58.4 to 57.2 ms press, and `ui-ring.swift` 2.81 to 2.80 ms first frame, 7.30 to 7.84 ms press and 4.01 to 3.86 ms stall. Every change is within its threshold. Reading a style node with two integer comparisons instead of a set lookup took the view-tree build down about 5%. `Machine.swift` gained the shape-closure flag on recorded actions and the `GeometryReader` count, both outside the dispatch loop; alone, the round's first `Machine.swift` changes measured 1919 to 1929 ms on the VM benchmark.

Round 28 measured its last code commit against a release build of round 27's `2a333db`, as the middle of five runs alternated: compile-500-lines 3.34 to 3.34 ms, VM 1930 to 1931 ms, `vm-object-properties.swift` 300 to 302 ms, view-tree 2.88 to 2.80 ms view, 2.69 to 2.62 ms rebuild, 516 to 512 ms first frame, 135 to 131 ms press and 106 to 107 ms stall, `ui-rows.swift` 104 to 103 ms first frame, 82 to 82 ms press and 81 to 79 ms stall, `ui-dashboard.swift` 1.91 to 1.90 ms compile, 22.5 to 22.4 ms press and 23.4 to 22.9 ms stall, `ui-settings-form.swift` 11.4 to 11.7 ms press, `ui-editable-rows.swift` 78.9 to 80.3 ms press, `ui-long-action.swift` 56.5 to 57.0 ms press and 10.1 ms stall, and `ui-ring.swift` 7.43 to 7.60 ms press. The ring's press is noise rather than drift: against round 26's `2cfe38b` it measured 7.44 to 7.16 ms for this head, and 6.91 to 8.05 ms for `2a333db` in the next five runs, so the same binaries move by 15% between sets of runs.

Round 30 measured its last code commit against a release build of round 29's `b4a965a`, as the middle of five runs alternated: compile-500-lines 3.37 to 3.42 ms, VM 1949 to 1936 ms, `vm-object-properties.swift` 300.5 to 300.3 ms, view-tree 2.89 to 2.90 ms view, 2.60 to 2.67 ms rebuild, 520 to 516 ms first frame, 134 to 134 ms press and 109 to 107 ms stall, `ui-rows.swift` 0.87 to 0.86 ms view, 111.8 to 110.2 ms first frame and 82.6 to 91.0 ms press, which a second set of five measured at 89.3 to 90.6 ms, `ui-dashboard.swift` 1.93 to 1.92 ms compile and 22.3 to 23.8 ms press, `ui-settings-form.swift` 1.20 to 1.17 ms compile and 9.9 to 11.3 ms press, `ui-editable-rows.swift` 0.67 to 0.69 ms view and 79.9 to 80.2 ms press, `ui-ring.swift` 7.2 to 6.3 ms press, and `ui-long-action.swift` 55 to 53 ms press. Every change is within its threshold. `Machine.swift` did not change; each `ForEach` row node now holds its id's identity kind as a third argument.

Round 31 measured its last code commit against a release build of round 30's `4debf18`, as the middle of five runs alternated: compile-500-lines 4.03 to 4.09 ms, VM 2058 to 2036 ms, `vm-object-properties.swift` 310 to 311 ms, view-tree 2.91 to 2.91 ms view, 2.72 to 2.82 ms rebuild, 538 to 555 ms first frame, 141 to 140 ms press and 115 to 110 ms stall, `ui-rows.swift` 0.89 to 0.86 ms view, 121 to 119 ms first frame and 91.9 to 92.6 ms press, `ui-dashboard.swift` 2.19 to 2.12 ms compile and 21.8 to 23.9 ms press, `ui-settings-form.swift` 1.25 to 1.22 ms compile and 10.7 to 10.4 ms press, `ui-editable-rows.swift` 0.67 to 0.66 ms view and 82.1 to 82.4 ms press, `ui-ring.swift` 5.6 to 7.0 ms press, and `ui-long-action.swift` 0.29 to 0.32 ms compile and 52.9 to 54.7 ms press. Every change is within its threshold. The machine was busy with another project's simulator UI tests throughout, which put compile-500-lines near 4 ms for both binaries, against 3.4 ms in round 30. `Machine.swift` gained `isBuildingRootView`, set in `beginCall`, outside the dispatch loop; alone it measured 1934 ms on the VM benchmark against the 1956 ms baseline.

Round 32 measured its last code commit against a release build of round 31's `0f2b1ac`, as the middle of five runs alternated, at a load average of about 2: compile-500-lines 3.40 to 3.42 ms, VM 1930 to 1940 ms, `vm-object-properties.swift` 299 to 300 ms, view-tree 2.79 to 2.77 ms view, 2.58 to 2.56 ms rebuild, 510 to 507 ms first frame, 133 to 131 ms press and 103 to 99 ms stall, `ui-dashboard.swift` 1.92 to 1.93 ms compile and 22.3 to 22.4 ms press, `ui-settings-form.swift` 1.15 to 1.15 ms compile and 11.5 to 11.3 ms press, `ui-rows.swift` 0.87 to 0.85 ms view, `ui-editable-rows.swift` 79.9 to 79.3 ms press, `ui-ring.swift` 6.80 to 6.93 ms press and `ui-long-action.swift` 57.8 to 57.8 ms press, all within noise. Resolving a mixed generic view argument once, where it had been resolved in a probe and again by the call, took arguments nested 17 deep from 7.6 s to under 20 ms in `dui check`, and a chain of 20,000 view helpers stays at about 0.3 s.

Round 33 measured its last code commit against a release build of round 32's `019d075`, as the middle of five runs alternated, at a load average of about 2 to 3: compile-500-lines 3.44 to 3.43 ms, VM 1927 to 1940 ms, `vm-object-properties.swift` 300.1 to 300.5 ms, view-tree 2.78 to 2.85 ms view, 2.58 to 2.60 ms rebuild, 515 to 514 ms first frame, 137 to 130 ms press and 107 to 106 ms stall, `ui-rows.swift` 0.86 to 0.86 ms view and 82.4 to 86.2 ms press, `ui-dashboard.swift` 1.98 to 2.00 ms compile and 23.3 to 22.5 ms press, `ui-settings-form.swift` 1.21 to 1.17 ms compile and 11.7 to 11.4 ms press, `ui-editable-rows.swift` 81.3 to 81.4 ms press, `ui-ring.swift` 7.24 to 6.57 ms press and `ui-long-action.swift` 57.7 to 56.0 ms press, all within noise; `Machine.swift` did not change. Journaling the tables a probe writes, where each probe had copied them, took a `dui check` of 2,000 overloaded closure calls after 30,000 earlier closures from 1.45 s at `019d075` to 0.76 s (0.72 s at `0f2b1ac`), and after 10,000 closures from 0.53 to 0.31 s. A chain of 20,000 view helpers checks in 0.32 s at both `019d075` and this round, against 0.29 s at `0f2b1ac`, so its rise did not come from the table copies; its cause is not found.

Round 34 added the math functions of Darwin's library and `min` and `max` of many arguments, in the resolver, the IR and bytecode library tables and the VM's number operations, outside the dispatch loop. Release builds on this machine, the middle of five runs, were: compile-500-lines 3.48 ms at the first code commit and 3.62 ms at the last, under a load average of about 13 from the build just before, against 3.4 to 3.6 ms in recent rounds; VM 1934 ms and `vm-object-properties.swift` 301 ms at the first code commit, against baselines of 1956 and 294 ms. `Machine.swift` did not change, and no build of round 33's head was alternated with these, so the compile figure is within the noise of this machine but not proven equal. The checks were a full `swift test` (exit 0) and `DYNAMIC_UI_SWIFTSYNTAX_FROM_SOURCE=1 swift build --scratch-path .build/from-source` (exit 0), because `Package.swift` gained the resolve to bytecode edge.

Round 35 accepted statements in view builders and view bodies: `var`, several root views, bodies and helpers that end in `return`, ternaries and parenthesized views, and `if` and `switch` expressions as helpers, in the resolver only (`ResolveViewBuilders.swift`, the new `ResolveViewChoices.swift`, a hook in `returnStatement` and one in `recordUse`). Release builds on this machine, the middle of five runs, under a load average of about 4: compile-500-lines 3.48 ms against 3.48 ms for round 34's head in runs alternated with it (3.51 ms in five runs before the change); `ui-dashboard.swift` 1.98 ms compile, 0.78 ms view and 0.73 ms rebuild against 2.00, 0.77 and 0.75 ms at round 34's head; VM 1937 ms and `vm-object-properties.swift` 302 ms, with `Machine.swift` unchanged; `view-tree.swift` 2.93 ms view and 2.72 ms rebuild, and `ui-rows.swift` 0.86 ms and 0.79 ms. No number moved past its threshold.

Round 35's review fixes moved the capture check for a view's `var` out of probes into a pass after every body, counted choices of views toward the view depth limit, and rejected a local holding a received view. In runs alternated with round 34's head, the middle of five: compile-500-lines 3.43 ms against 3.45 ms, and `ui-dashboard.swift` 1.97 ms compile, 0.76 ms view and 0.72 ms rebuild against 1.94, 0.79 and 0.73 ms, all within noise.

Round 35's second review fixes decided the capture rule by the variable's owner, rejected closures over a mutable local returned from a function in a program with a view, and kept captures in a set. In runs alternated with round 34's head at a load average of about 2.6, the middle of five: compile-500-lines 3.44 ms against 3.42 ms, and `ui-dashboard.swift` 1.95 ms compile against 1.94 ms. An earlier set of five under a load average falling from 24 gave 3.64 against 3.54 ms and 2.11 against 1.95 ms, which the quieter set did not repeat.

Round 35's third review fixes rejected any change to a view builder's `var`, replaced the capture rules with one rule against closures that change a captured mutable local and may outlive it, and stopped builder inference for witnesses in extensions. In runs alternated with round 34's head at a load average of about 2, the middle of five: compile-500-lines 3.46 ms against 3.42 ms, and `ui-dashboard.swift` 1.96 ms compile against 1.94 ms, within the 15% threshold. First-draft checks match `check-output-r35.txt` on macOS and iOS, and `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 33.

Round 36 accepted strings as collections and `Character` and `Substring` as types, in the resolver (the new `ResolveCharacters.swift` and hooks in literal typing, member access, patterns and `ForEach` ids), five library operations in the IR and bytecode tables and the VM's text operations, and the range pattern comparison in `EmitStatements.swift`; `Machine.swift` did not change. Release builds on this machine, the middle of five runs alternated with round 35's head `0fd0a16`, at a load average of about 4: compile-500-lines 3.79 ms against 3.80 ms, VM 1925 ms against 1922 ms, and `vm-object-properties.swift` 298.7 ms against 298.9 ms, all within noise. First-draft checks match `check-output-r35.txt` on macOS and iOS (`check-output-r36.txt`), and `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 35.

Round 36's review fixes checked each reference argument's object kind while reading the view tree, in `Machine.swift` outside the dispatch loop, refused unknown types in the emitter, and keyed `Character` and `Substring` ids as `String`. Release builds, the middle of five runs alternated with round 35's head `0fd0a16` at a load average of about 3 to 4: compile-500-lines 3.46 ms against 3.46 ms, VM 1921 ms against 1921 ms, `vm-object-properties.swift` 299.5 ms against 299.3 ms, view-tree 2.79 ms view and 2.59 ms rebuild against 2.81 and 2.61 ms, and 128.9 ms press against 128.3 ms, `ui-dashboard.swift` 1.96 ms compile, 0.77 ms view, 0.74 ms rebuild and 23.3 ms press against 1.98, 0.78, 0.72 and 23.0 ms, all within noise.

Round 36's second review fixes made `Stmt.assigns` count every writing statement, gave `Character` and `Substring` ids identity kinds of their own and let the collection `split` take a negative `maxSplits`; `Machine.swift` did not change. Release builds, the middle of five runs alternated with `0fd0a16` under a load average falling from 9 to 3: compile-500-lines 3.52 ms against 3.61 ms, VM 1947 ms against 1955 ms, and `vm-object-properties.swift` 307.6 ms against 304.0 ms, which a second set of five at a load average of about 6 measured at 303.4 ms against 302.5 ms, all within noise.

Round 36's third review fixes hoisted an append's argument through a dictionary default before the default, decided the `split` overload at resolve time, and added hand-built tests of the view argument kind checks; no emitter or VM hot path changed, so no benchmark was rerun. A full `swift test` passed.

Round 37 read conformances declared in extensions, let extensions add members to `Int`, `Double`, `String`, `Bool`, `Date` and `Color`, and added `Comparable` and the program's own protocols, in the resolver (the new `ResolveLibraryExtensions.swift`, `ResolveComparable.swift` and `ResolveProtocols.swift`, with hooks in conformance reading, member lookup, coercion and casts), an `ordering` on the IR's struct and enum declarations, and an ordering call in the emitter's comparison; existentials are synthesized enums, so the VM did not change and `Machine.swift` was not touched. Release builds, the middle of five runs alternated with round 36's head `69f6752`, base first, at a load average falling from 6 to 3: compile-500-lines 3.88 ms against 3.73 ms, VM 1992 ms against 1975 ms, and `vm-object-properties.swift` 307.5 ms against 309.1 ms; a second set of five compile runs with the head first, at a load average of about 3, gave 3.66 ms against 3.57 ms (resolve 1.68 against 1.66 ms), all within the thresholds. First-draft checks match `check-output-r36.txt` on macOS and iOS (`check-output-r37.txt`), and `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 36.

Round 37's review fixes gave protocol dispatch functions a case only for conformers' own witnesses, with one fallback for defaults and archetypes, added protocol limits, the lookup rule inside library extensions and the `Sendable`, actor and access checks, all in the resolver, plus a flag on the IR's enum declaration; `Machine.swift` did not change. Release builds, the middle of five runs alternated with round 36's head `69f6752`, base first, at a load average falling from 4 to 3: compile-500-lines 3.56 ms against 3.54 ms, VM 1974 ms against 1963 ms, and `vm-object-properties.swift` 304.8 ms against 302.0 ms, all within noise. A program with 20,000 requirements and 15,000 functions generic over the protocol, which the round's first build had not finished checking after 90 s at 1.2 GB, is rejected at the requirement limit in 1.8 s in a debug `dui check`.

Round 37's second review fixes charged array copies made before a write to the running slice and the step limit, through a branch on `ensureUnique`'s result in the dispatch loop's array instructions and a non-inlined `copyForWriting`, refused unchecked throwing calls in the emitter, and rejected near-miss protocol members, effectful protocol extension members and mutating requirements through existentials in the resolver. Release builds, the middle of five runs alternated with round 36's head `69f6752`, base first, at a load average of about 6: compile-500-lines 3.87 ms against 3.83 ms, VM 2071 ms against 2039 ms (1.6%, within the 5% threshold), and `vm-object-properties.swift` 311.4 ms against 316.6 ms.

Round 37's third review fixes made copy charges exact at any quantum, adding what exceeds a slice to the step total in `takeSliceCharge(from:)` and taking binding copies after the `binding` instruction, and rejected near-miss protocol members, non-literal defaults in library extensions and further protocol shapes in the resolver. Release builds, the middle of five runs alternated with `69f6752`, base first, at a load average falling from 14 to 6: compile-500-lines 3.89 ms against 3.70 ms (the first pairs ran at the highest load), VM 1945 ms against 1984 ms, and `vm-object-properties.swift` 303.5 ms against 309.6 ms. Appending 100,000 `Int`s to an `@State` array in one action rebuilt in 3.2 ms in a release `dui bench`, while 70,000 calls of a `mutating` method that appends to an array in an `@State` struct took 303 ms, since that path copies the array on every call. First-draft checks match `check-output-r36.txt` on macOS and iOS again, and `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS.

Round 38 added JSON encoding: `JSONEncoder` and `EncodingError` in the resolver (the new `ResolveJSONEncoding.swift`, one coding schema walk shared with decoding in `ResolveJSON.swift`, and hooks in conformance reading, member access, calls, assignments, errors and the custom shape purity check), one library operation in the IR and bytecode tables, one trap reason, and the VM's new `LibraryJSONEncoding.swift`; `Machine.swift` did not change. Release builds, the middle of five runs alternated with round 37's head `9f380f4`, base first, at a load average rising from 4 to 7: compile-500-lines 3.58 ms against 3.56 ms (resolve 1.67 against 1.66 ms), VM 1922 ms against 1921 ms, and `vm-object-properties.swift` 298.8 ms against 301.7 ms, all within noise. Encoding 76,000 small structs, 5.5 MB of JSON, took about 380 ms in a release `dui bench` beyond building them. First-draft checks match `check-output-r37.txt` on macOS and iOS (`check-output-r38.txt`), and `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 37; no census or first-draft program uses `JSONEncoder`.

Round 38's review fixes chose the encoding thread by the schema's nesting too, capped one encode at 5,000 values, shared one host memory budget, restricted encoder and decoder setting writes to a `let` its own function made or to top-level code, let generic functions constrain a parameter to `Encodable` or `Codable`, and charged decoding and the `Data` conversions through the slice charge; `Machine.swift` did not change. Release builds, the middle of five runs alternated with `9f380f4`, base first, at a load average falling from 6 to 3: compile-500-lines 3.51 ms against 3.50 ms, VM 1898 ms against 1906 ms, and `vm-object-properties.swift` 299.5 ms against 300.0 ms, all within noise. Reading and encoding 7,000 nodes took 7.1 ms in release, 14,000 took 9.7 ms and 532,000 took 322 ms, which set the cap.

Round 38's second review fixes computed the encoding schema's nesting once per type in the resolver and cached parsed schemas in the VM, capped encoded strings and keys at 524,288 bytes and `String`/`Data` conversions at 8,000,000 bytes, made setting writes follow configure-then-use, threw `EncodingError` past 1,024 levels, decided coding constraints with one predicate and rejected reading decoder settings; `Machine.swift` did not change. Release builds, the middle of five runs alternated with `9f380f4`, base first, at a load average falling from 12 to 4: compile-500-lines 3.62 ms against 3.61 ms, VM 1952 ms against 1960 ms, and `vm-object-properties.swift` 307.6 ms against 308.0 ms, all within noise. Encoding a 512 KB string took 1.7 ms in release, converting 8 MB to `Data` 0.6 ms and back to a `String` 3 ms.

Round 38's third review fixes restricted settings writes to plain statements in the coder's own block with written-out values, counted pretty-printing indentation toward the text cap, checked `Encodable`-only types where they are encoded, and memoized the `Codable` field checks for the whole check; `Machine.swift` did not change. Release builds, the middle of five runs alternated with `9f380f4`, base first, at a load average of about 4.5: compile-500-lines 3.63 ms against 3.60 ms, within the threshold. A chain of 500 `Codable` structs, each holding an optional and an array of the next, took 2,974 ms to compile before the memoized field checks and 94 ms after, against 74 ms for the same chain without `Codable`.

Round 39 added `Date` values to Swift Charts: a date plottable node, API -73, in the resolver (the new `ResolveChartDates.swift`, the plottable path in `ResolveViewCalls.swift`, date domains in `ResolveChartDecorations.swift`), an `acceptsDates` flag the generator sets on the `X` and `Y` plottable groups with `Date` cases in their bridge switches, the hand-written `plottable(_:as: Date.self)` and date domain in `ChartContent.swift`, and `leDouble` for a `Date` range's bound check in the compiler; `Machine.swift` did not change. Release builds, the middle of five runs alternated with round 38's head `5ed9d58`, base first, at a load average falling from 4.4 to 3.0: compile-500-lines 3.66 ms against 3.66 ms, VM 1962 ms against 1966 ms, `vm-object-properties.swift` 305.7 ms against 305.2 ms, `ui-dashboard.swift` 2.10 ms compile, 0.79 ms view, 0.74 ms rebuild and 27.5, 20.0 and 21.6 ms in a window against 2.12, 0.79, 0.75, 27.4, 20.2 and 21.6 ms, and `view-tree.swift` 2.96 ms view, 2.69 ms rebuild and 505, 133 and 105 ms against 2.91, 2.70, 507, 131 and 106 ms, all within noise. A native build drew Charts over dates from year 1 to 9999 with every unit, and over ±1e12 seconds, in 4 to 80 ms, but hung for over 100 s on `AxisMarks(values: .stride(by: .day))` over 1970 to 2100 and aborted over years 1 to 9999, so strides stay rejected. The extreme sweep used 14,767 of its 15,000 draws. First-draft checks match `check-output-r38.txt` on macOS and iOS (`check-output-r39.txt`), and `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 38; no census or first-draft program plots a `Date`, as `07-stock.swift` keeps its dates as strings.

Round 39's review fixes read `Calendar.Component` in `unit:` only when `Calendar` is Foundation's, through the shared `isFoundationDateName`, and added tests only: a generator guard that only mark initializers' `x`, `y`, `xStart`, `xEnd`, `yStart` and `yEnd` take dates on macOS and iOS, a rendered program for dates in `yStart`/`yEnd`, `RuleMark` and `RectangleMark` spans, `AreaMark(xStart:xEnd:y:)` and a date as a `LineMark`'s y, and extreme view cases for each unit binned against a ±1e12-second domain and the reverse. A native build drew all of those in 2 to 70 ms, so no further bound was needed. An accepted program shows that `swiftc` compares a date with a NaN interval as the engine does, false for every comparison but `!=`. No hot path changed, so no benchmarks were run.

Round 39's second review fixes made every check that a name still means Foundation's or SwiftUI's type, for dates, JSON, networking, geometry and `Path`, go through one helper, `isUnshadowedLibraryName`, which also sees types nested in the enclosing declarations, so a nested `Calendar`, `Date` or `JSONEncoder` is the program's own, as in Swift. A program protocol named `Calendar` is rejected where it is declared, and a generic view parameter named `Calendar` is rejected with its data-only generic view, so neither reaches the unit check. A second rendered program compares dates as the `y` of `AreaMark` and `RectangleMark`, `yStart`/`yEnd` dates in `RuleMark`, `RectangleMark` and `AreaMark`, and a `RectangleMark` with dates on both axes, and the extreme view test adds ±1e12-second `yStart`/`yEnd` spans with every unit against a 60-second `chartYScale` domain, which a native build drew in 2 to 65 ms. No hot path changed, so no benchmarks were run.

Round 39's third review fixes put every "is this still the library's type" check behind one rule in the new `ResolveLibraryNames.swift`, which also counts generic parameters in effect and leaves out the `Task` handle and `CancellationError` the engine declares, so a nested `Task` is the program's own and its static members and initializer run as in Swift. Top-level functions whose names start with an uppercase letter, and generic parameters named like a library type other than the names SwiftUI's own generics use, are rejected where they are declared; a view call named like a generic parameter, such as `Label(...)` inside `struct Row<Label: View>`, is rejected as Swift rejects it. A `dui check` of the 1,245 accepted, rendered, interactive, trapping, iOS, example, first-draft, census and benchmark programs gave the same verdicts before and after, apart from one interactive program that round 40 made pass. The compared date charts now use one value type per axis; the old `AreaMark(xStart:xEnd:y:)` over a category drew nothing in either build, and the cached `swiftc` output of the old programs held no `Charts: ` lines. Release compile-500-lines, the middle of five runs alternated with `f9ff287`, base first, at a load average of about 5: 3.73 ms against 3.68 ms (resolve 1.77 against 1.72 ms), within the 15% threshold; the base predates round 40, whose observers are in both numbers' difference. First-draft checks match `check-output-r39.txt` on macOS and iOS, and `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS.

Round 40 ran `willSet` and `didSet` on stored properties of structs and final classes, lowered in the compiler (the new `EmitObservers.swift`, an `.observed` place in `EmitPlaces.swift`) and declared in the resolver (the new `ResolvePropertyObservers.swift`, with hooks in stored properties, definite initialization, bindings, hashed collections, `swap`, statics and locals); a property without observers compiles to the same bytecode, and `Machine.swift` did not change. Release builds, the middle of five runs alternated with round 39's head `f9ff287`, base first, at a load average falling from 5.8 to 2.9: compile-500-lines 3.68 ms against 3.69 ms, VM 1957 ms against 1973 ms, `vm-object-properties.swift` 305.2 ms against 305.6 ms, `ui-dashboard.swift` 2.13 ms compile, 0.79 ms view, 0.75 ms rebuild and 27.3, 21.0 and 21.1 ms in a window against 2.08, 0.79, 0.76, 27.5, 19.5 and 20.7 ms, and `ui-editable-rows.swift` 0.53 ms compile, 0.68 ms view, 0.61 ms rebuild and 41.0, 73.0 and 72.7 ms against 0.54, 0.68, 0.62, 42.2, 72.8 and 72.5 ms, all within noise. 10,000 appends to an array property whose `didSet` ignores `oldValue` run within 1,000,000 steps, in a class and in a struct, while one that reads `oldValue` copies the array each time, as Swift does, and stops at that limit. First-draft checks match `check-output-r39.txt` on macOS and iOS (`check-output-r40.txt`), and `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 39; no census or first-draft program declares a property observer.

Round 40's review fixes made a `didSet` that names its parameter work on a copy, as `swiftc` does, let a control bound to a same-named field that has no observer or setter resolve normally, and rejected `swap` through an observed property; the resolver alone changed, so no benchmarks were run. A `defer` in an initializer or an observer writes storage directly in `swiftc` as in the engine, so that suspected finding was dismissed with an accepted program. The second review's fixes skip a simple `didSet` when the throwing call that changed the property in place throws, as `swiftc` does, except in an `@Observable` class, and reject accessors on a `var` with several variables; bytecode for properties without observers is unchanged, so no benchmarks were run. The third review's fix sets a caught error aside while observers run after a throwing call, so a `try` inside an observer neither misfires on it nor clears it, and checks a throwing `inout` method call or a call whose `inout` argument is not first, which had failed with an internal diagnostic; a place without observers emits the same instructions, because the error is set aside only when the place runs observers, so no benchmarks were run.

Round 41 formatted values in text: `\(value, format:)` for `Int` and `Double` number styles, `\(date, format: .dateTime...)` and `\(date, style:)` in every `LocalizedStringKey` title, as formatted parts, APIs -74 to -76, that the bridge appends through SwiftUI's own interpolation (the new `ResolveFormattedParts.swift` and `FormattedTextParts.swift`), and number styles with `significantDigits`, computed precisions and ranges, `grouping`, `sign(strategy:)` and scientific notation (the new `ResolveNumberStyles.swift`, and `NumberFormats.swift` in `EngineVM`, shared by `formatted` and the bridge). `Machine.swift` and the `run` loop did not change. Release builds, the middle of five runs alternated with the base `ac8154f`, base first, at a load average from 4.2 to 2.2: compile-500-lines 3.63 ms against 3.60 ms (resolve 1.71 against 1.71 ms), VM 1914 ms against 1920 ms, `vm-object-properties.swift` 298.9 ms against 301.5 ms, `ui-dashboard.swift` 2.04 ms compile, 0.78 ms view, 0.73 ms rebuild and 27.3, 22.0 and 21.8 ms in a window against 2.06, 0.77, 0.72, 26.9, 22.3 and 23.1 ms, and `view-tree.swift` 2.80 ms view, 2.61 ms rebuild and 499, 130 and 103 ms in a window against 2.83, 2.62, 505, 130 and 104 ms, all within noise. A `fractionLength` or `significantDigits` of 1e9 or `Int.max` traps at once instead of having Foundation build a pattern of that many characters. First-draft checks match `check-output-r40.txt` on macOS and iOS (`check-output-r41.txt`), and `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 40; no census program fails on formatting, and none interpolates a format style. The extreme-value sweep used 14,767 of its 15,000 draws.

Round 41's review fixes accepted a precision written with a prefix operator, such as `.fractionLength(-digits)`, which traps when negative as Foundation does, and a half-open `Range<Int>` precision, passed to Foundation's own half-open form; they added CGFloat format programs (the interpolation and `Text(_:format:)` forms `swiftc` accepts, compared, and `formatted(.number)` on a `CGFloat`, which `swiftc` rejects and the engine accepts, kept as a known divergence), a rendered program for ternary titles, and formatted titles at the precision and date bounds in the extreme view test. Only the resolver and the format table changed, outside the VM's `run` loop and the bridge's `renderView`, so no benchmarks were run.

Round 42 made error text exact where it can be and added timers. Errors: `localizedDescription` of a program error without a description is Foundation's fallback, asked for through a new library operation with the domain `program.TypeName`, `program` being the module name the conformance harness now passes to `swiftc` explicitly, and the error's code (1 for a struct, the raw value of an `Int` enum, otherwise the case's tag with payload cases first); the `any Error` description switch and the code functions are built once every error type is known, which also fixed a host crash when a `URLError` thrown from a function declared before the first catch was described; and printing an `any Error` is accepted in a catch that no `URLError`, `DecodingError` or `EncodingError` can reach (the new `ResolveErrorFlow.swift`). Timers: `let timer = Timer.publish(every:on:in:).autoconnect()` in `ContentView` with `.onReceive(timer)` on the outermost views of its body (the new `ResolveTimers.swift`, `Timers.swift` in `EngineVM` and `Engine`, and API -77), ticking on the host clock as one batch per tick. `Machine.swift` gained one stored property and a branch in `viewNode`, which reads the finished tree, outside the `run` loop; the bridge gained one case in `SpecialView`. Release builds, the middle of five runs alternated with the base `f2744fd`, base first, at a load average falling from 10 to 2.5: compile-500-lines 3.64 ms against 3.62 ms (resolve 1.74 against 1.73 ms), VM 1912 ms against 1913 ms, `vm-object-properties.swift` 301.9 ms against 301.9 ms, `ui-dashboard.swift` 2.05 ms compile, 0.77 ms view, 0.75 ms rebuild and 26.8, 21.5 and 23.4 ms in a window against 2.06, 0.76, 0.73, 28.1, 23.2 and 24.5 ms, and `ui-long-action.swift` 36.1 ms rebuild, 57.1 ms press to frame and a 10.1 ms longest stall against 36.2, 55.8 and 10.1 ms, all within noise. The new `dui show` measured an idle program: a 1-second timer that increments a counter used 168 and 170 ms of processor time over 10 seconds in two runs, against 124 and 128 ms for the same program without the timer, about 4.5 ms per tick and nothing between ticks; a 10 ms timer ticked 300 times in 3 seconds, with ticks 8 to 11 ms apart. First-draft checks match `check-output-r41.txt` on macOS and iOS (`check-output-r42.txt`), and `Scripts/census.sh` passes 33 of 40 on macOS and 38 of 40 on iOS, against 32 and 37 in round 41: `11-timer.swift` now passes on both; `13-quiz.swift` still fails, because it interpolates an error that can be a `URLError` from `URLSession` or a `DecodingError`, whose Foundation text holds request details and `NSError` user info in an order that changed between two runs of the same `swiftc` build.

Round 41's second review fixes reject literal precisions that always trap (outside 0 to 10,000, or a literal range with reversed bounds), accept a modifier written twice with the later one winning and both evaluated, as in Swift, reject `formatted(_:)` with a number or percent style on a `CGSize`, `CGPoint` or `CGRect` member, and charge each number format its pattern and output length as steps through the slice charge. 50,000 formats at `fractionLength(10_000)` took 5.58 s in a release `dui run` against 0.12 s at precision 2 and counted as 50,000 steps; they now count as about 10,000 steps each, so a body with a 100,000,000 step limit stops in 1.4 s in a debug test, a task looping on them stops at its event limit with no main-thread gap over 40 ms, and a shape formatting them in `path(in:)` stops at its own budget in 0.1 s instead of running for seconds.
Release builds after these fixes, the middle of five runs alternated with `ac8154f`, base first, at a load average near 5, with round 42 also in the head: compile-500-lines 3.58 ms against 3.54 ms, VM 1898 ms against 1900 ms, `vm-object-properties.swift` 296.9 ms against 302.0 ms, and `ui-dashboard.swift` 2.03 ms compile, 0.78 ms view, 0.75 ms rebuild and 25.9, 22.9 and 22.7 ms in a window against 2.01, 0.77, 0.72, 25.8, 25.0 and 22.8 ms, all within noise. A top-level loop of 50,000 formats at precision 10,000 still runs its 5.6 s in a release `dui run`, because its charged 500 million steps are under the default limit of 2 billion.

Round 42's review fixes: an error type's own `localizedDescription` is used for its static type and ignored through `any Error`; stored `errorDescription` and `failureReason` are found like computed ones; enum error codes count only cases whose payload takes storage, as a `swiftc` build showed for empty structs and one-case enums, and an enum with a payload of unknown size is rejected; a tick queued behind `cancel()` does not run, and every stop cancels timer wakes; modifiers after `.onReceive` are limited to those a `swiftc` probe showed keep the subscription (`.id` did not), `cancel()` to action closures, and `ContentView` created by any initializer is rejected; Foundation's error texts are read from the system tables in the user's language, since a host app with only a German localization changed them before; and the macOS `swiftc` cache key now includes the compiler arguments, so the whole cache was rebuilt once. Release builds, the middle of five runs alternated with the base `f2744fd`, base first, at a load average from 2.9 to 2.4: compile-500-lines 3.57 ms against 3.54 ms (resolve 1.69 against 1.68 ms), VM 1894 ms against 1894 ms, and `vm-object-properties.swift` 298.6 ms against 298.5 ms, all within noise. `Scripts/census.sh` still passes 33 of 40 on macOS and 38 of 40 on iOS. On iOS, `Scripts/test-ios.sh resources`, which now includes `errors.swift`, passed on its second run; the first differed by 195 pixels in the `TabView` bar of `controls.swift`.

Round 43 added state-driven navigation: `navigationDestination(isPresented:)` and `(item:)` (the new `ResolveNavigationPresented.swift`), lowered to a `.presented` entry case and two closures in the navigation context, `present` and `serialAt`, with no change to the VM's `run` loop or the bridge. Pushes SwiftUI would reorder stop with the new `navigationWouldReorder`, and a stack holds at most 256 pushed screens (`navigationTooDeep`), checked before each push and before a path is reconciled: a `@State` path of 100,000 values, which before held the main thread for more than three minutes in a debug `dui run`, now stops in under 15 ms in a debug engine test. `NavigationPath` stays rejected. Release builds, the middle of five runs alternated with the base `80591e4`, base first, at a load average falling from 6.4 to 2.5: compile-500-lines 3.54 ms against 3.54 ms (resolve 1.68 against 1.67 ms), VM 1894.5 ms against 1894.1 ms, `vm-object-properties.swift` 295.4 ms against 299.0 ms, `ui-dashboard.swift` 2.01 ms compile, 0.77 ms view, 0.73 ms rebuild and 25.2, 23.1 and 22.5 ms in a window against 2.00, 0.77, 0.72, 25.4, 23.2 and 22.5 ms, and `view-tree.swift` 2.81 ms view, 2.60 ms rebuild and 476.2, 124.6 and 95.9 ms in a window against 2.81, 2.61, 475.4, 124.7 and 94.7 ms, all within noise. First-draft checks match `check-output-r42.txt` on macOS and iOS (`check-output-r43.txt`), and `Scripts/census.sh` still passes 33 of 40 on macOS and 38 of 40 on iOS.

Round 42's second review fixes: live windows now order front and out without AppKit's window animation, which had left one dispatch worker thread blocked in an `NSAnimation` per window, so after about 64 windows in one process the global queue ran nothing and the `AsyncImage` live test's transport never answered (the cause of the failure `Docs/Pending.md` had carried since round 31); the timer placement and `cancel()` rules now follow the resolved SwiftUI callee rather than a name, a tree with one timer received twice stops with `timerReceivedTwice`, an error type's own `localizedDescription` works without imports and one only a protocol extension declares is rejected as ambiguous, as `swiftc` rejects it. The program's function names are collected only when a timer rule needs them: with them collected for every program, compile-500-lines took 3.62 ms against 3.53 ms for `f2744fd` (resolve 1.76 against 1.67 ms, middle of five, alternated, load about 2.3); collected lazily it took 3.53 ms (resolve 1.68 ms). `Scripts/census.sh` still passes 33 of 40 on macOS and 38 of 40 on iOS, and the `Live windows` suite passed three runs in a row.

Round 43's review fixes: a state-driven screen's context reads the stack's live entries, so a `navigationDestination(for:)` inside it no longer traps with `invalidRange` on the render that pushes it; closing a lower destination in code while a higher one is shown stops with `navigationWouldReorder`, since a `swiftc` probe wrote the higher binding a frame later; screens closed in the same batch are dropped before a push, so two destinations swap as in the `swiftc` build; a view that leaves with its destination closed drops the screen; a push in a split view column, a presentation or a `List` reached through a child view stops, after a `swiftc` probe showed the split column case pushing; the lazy container check stops at content shown elsewhere; the close and shown closures are made only while a destination is wanted; and one render builds at most 256 pushed screens across nested stacks. No benchmark program uses a navigation stack, so the benchmarks were not rerun.

Round 42's third review fixes made the `cancel()` rule closed: the resolver marks, by syntax node, the closures it resolves as the action of a bridged SwiftUI API (`Button`'s action and the other action-typed arguments of the generated table, `onChange`, `.task` and `onReceive`) and the closures of the library's `withAnimation`, and `cancel()` is accepted only inside a marked action, so a `Button` label, a closure value or enum case named like an action, and program functions of any name are rejected without a list of names or a scan of the program's function names, which is gone. `LiveWindowThreadTests` moved into `OneAtATimeOnTheMainActor` and opens 80 windows, so its queue check fails without the window fix. Release compile-500-lines, middle of five alternated with `f2744fd`, base first, at a load average of about 3.8: 3.52 ms against 3.54 ms (resolve 1.67 against 1.68 ms), within noise.

Round 43's second review fixes: the checks that decide whether a state-driven screen is still wanted read a computed binding's getter instead of the copy its own site last rendered; a dropped screen's binding is written again, as a `swiftc` probe showed, while a binding the program closes pops quietly; a new stack, a presentation's content and a toolbar's items clear the list flag; the `List` check runs only in a stack's `present`, so a destination in a `List` with no stack does nothing; the screen counter resets once per render; the lazy container check skips only a link's destination closure; closed screens are dropped wherever they sit above a link screen; and the interactive harness now fails when the engine stopped, which it did not notice before. No benchmark program uses navigation.

Round 44 recorded each state write's transaction and rebuilds once per animation group. After its review fixes, measured against a release build of round 43's `795229c`, as the middle of five runs alternated at a load average from 2.7 to 3.5: compile-500-lines 3.67 to 3.68 ms, VM 1926 to 1947 ms, `vm-object-properties.swift` 306 to 305 ms, view-tree 2.80 to 2.79 ms view, 2.60 to 2.60 ms rebuild, 481 to 478 ms first frame, 126 to 126 ms press and 96 to 97 ms stall, `ui-rows.swift` 97 to 98 ms first frame, 78 to 76 ms press and 75 to 72 ms stall, `ui-settings-form.swift` 11.4 to 12.5 ms press, `ui-editable-rows.swift` 74.3 to 74.9 ms press, and `ui-long-action.swift` 58.2 to 58.5 ms press. `ui-dashboard.swift`, alternated ten times at a load average below 2.4, gave 23.3 to 23.4 ms press and 22.5 to 22.4 ms stall, so the 22.3 to 24.5 ms of the round's first measurement was load. None of these presses runs `withAnimation`, so each publishes once. `ui-animated-toggle.swift`, added in this round, publishes two groups per press: rebuild 0.23 to 0.44 ms, because it renders twice, press to frame 27.0 to 28.3 ms and longest stall 25.7 to 19.3 ms. `vm-state-writes.swift`, added in the review, went from 160.6 to 164.4 ms, 2.3%: a write that does not span user code notes its storage in its first box load, `boxLoadRawNotingWrite` or `boxTakeRefNotingWrite`, so it adds no instruction; noting with a `binding` operation had cost 60%, and with its own instruction 9%. `vm-animation-scopes.swift` went from 4.71 to 2.89 ms, because transaction operations are now dispatched before every other library family and an animation equal to the last reuses its transaction; before those changes it had doubled. The dispatch loop gained three cases, `noteWrite` and the two noting loads.

Round 45 added the location capability. Programs that do not import `Capabilities` gain nothing new to compile or run: the resolver touches the capability table only with the import, the VM's new library operations sit in the network family behind the existing dispatch, and the machine gained two fields inside its network state, not in `Machine.swift`. Measured against a release build of round 44's `c4de279`, as the middle of five runs alternated at a load average from 1.6 to 3.5: compile-500-lines 3.55 to 3.54 ms, VM 1898 to 1905 ms (0.4%), `vm-object-properties.swift` 298.7 to 298.8 ms, `vm-state-writes.swift` 161.5 to 161.5 ms rebuild, and `ui-dashboard.swift` 2.01 to 2.01 ms compile, 0.77 to 0.78 ms view, 0.72 to 0.74 ms rebuild, 25.3 to 25.5 ms first frame, 23.0 to 23.0 ms press and 22.5 to 22.4 ms stall, all within noise. After the review, which made a literal returned from a `map` closure in a title a rejection, checked only for a title argument that is itself such a call or the left side of its `??`, compile-500-lines went from 3.55 to 3.58 ms (0.7%) and `ui-dashboard.swift` compile from 2.04 to 2.03 ms against `c4de279`, the middle of five alternated runs at a load average from 2.2 to 3.7, within noise. The second review widened that rule to follow a `map` closure's result through every step that keeps its element type; against `c4de279`, five alternated runs at a load average from 1.9 to 2.7, compile-500-lines was 3.74 base and 3.62 ms head and `ui-dashboard.swift` compile 2.03 and 2.03 ms, within noise. The third review made it fail-safe, walking every non-literal title argument for closures with literal results; against `c4de279`, five alternated runs at a load average from 1.7 to 2.5, compile-500-lines was 3.58 base and 3.56 ms head and `ui-dashboard.swift` compile 2.03 and 2.03 ms, within noise. The locks the second review added to `ManualClock`'s wakes and `URLSessionTransport.invalidate` guard a data race no test can trigger reliably, so they have no test, as `Docs/Pending.md` records.

After round 44's second review, against the same `795229c` build, as the middle of five runs alternated at a load average from 2.2 to 2.9: VM 1908 to 1902 ms, `vm-object-properties.swift` 299 to 302 ms, `vm-state-writes.swift` 159.6 to 163.7 ms, `vm-animation-scopes.swift` 4.39 to 2.87 ms, `ui-dashboard.swift` 23.1 to 23.0 ms press and 21.6 to 21.9 ms stall, and `ui-animated-toggle.swift` 0.22 to 0.45 ms rebuild, 27.2 to 28.7 ms press and 26.8 to 19.8 ms stall. The fixes left the dispatch loop's hot cases as they were; `noteWrite` now also registers an open `@Observable` access when its flag is set.

After round 44's third review, against the same `795229c` build, as the middle of five runs alternated at a load average from 2.0 to 2.4: VM 1897 to 1905 ms, `vm-object-properties.swift` 300 to 303 ms, `vm-state-writes.swift` 159.0 to 163.5 ms, `vm-animation-scopes.swift` 4.51 to 2.66 ms, `ui-dashboard.swift` 21.5 to 22.6 ms press and 21.9 to 21.7 ms stall, `ui-animated-toggle.swift` 0.22 to 0.47 ms rebuild, 25.4 to 29.1 ms press and 24.8 to 21.1 ms stall, and view-tree 2.80 to 2.80 ms view, 2.62 to 2.61 ms rebuild, 485 to 482 ms first frame, 128 to 127 ms press and 98 to 97 ms stall. The checks of this review run only in batches with several groups or an open `@Observable` access, and the presentation comparison only for batches with earlier groups.

## Baseline against swiftc -O and web

Measured on 2026-11-27 at commit `d9ac5ed` with the perf tooling added in the same commit as this section (no engine change), on an Apple M1 Pro with 16 GB, macOS 27.2.1 (26B131), macOS SDK 27.2, Swift 6.4.2 (swiftlang-6.4.2.1.9). The load average (1 minute) at the start of each measured run had a median of 2.15, from 1.39 to 2.92; no `swiftpm-testing-helper`, other `dui`, build or booted simulator was running. Every number is the median of 7 runs after 2 warm-up runs, and each run starts a new process. For each program the runs alternate the four sides, rotating which side goes first, so drift falls on all of them. A number marked with a spread varied by more than 15% (maximum minus minimum, over the median) across the 7 runs.

```sh
Scripts/perf-baseline.sh            # build, measure, print tables (about 25 minutes)
Scripts/perf-baseline.sh profile    # Time Profiler for the engine on ui-dashboard and ui-rows, and the swiftc -O ui-dashboard
Scripts/perf-baseline.sh report     # print the tables again from .build/perf/raw/latest
PERF_ONLY="ui-dashboard ui-rows" PERF_RUNS=5 Scripts/perf-baseline.sh
```

The script waits until the load average is below 3 (`PERF_MAX_LOAD`) and no stray test, build, `dui` or booted simulator is left. It writes every run's raw output to `.build/perf/raw/<time>/<program>/<side>/<run>.txt`, the tables to `.build/perf/results.md`, and the medians, minimums, maximums and spreads to `.build/perf/results.json` and `.build/perf/results.tsv`, so a later run after engine changes gives the deltas. Profiles go to `.build/perf/profiles/` (the `.trace` bundles, their `time-profile` XML exports and `summary.md`). The profiled processes are started with an empty environment, because a trace records the environment of the process it attaches to.

### The three sides

- **engine:** `dui perf <file> <steps>`, built by `swift build -c release`. It compiles the source, shows `LiveProgram` in an off-screen borderless window, and drives the steps with `LiveProgram.measure`, as `dui time` does.
- **swiftc -O:** the same source compiled with `swiftc -O -wmo -g -swift-version 6 -target arm64-apple-macos26.0` and the installed SDK, together with `Sources/ViewSnapshot/ViewSnapshot.swift`, `Sources/dui/PerfProbe.swift` and `Scripts/perf/NativePerfDriver.swift`, with `Button`, `Toggle` and `TextField` aliased to the recording controls, as `NativeCompiler.compiledTimed` does but in release. Both binaries record minimum OS 26.0 and SDK 27.2 (`otool -l`, `LC_BUILD_VERSION`). `-g` adds only debug information, so inlined frames such as `LiveSnapshot.fit()` show in profiles. Builds are cached under `.build/perf/native/`.
- **web:** `Scripts/perf/webhost/main.swift`, compiled with the same `swiftc` flags, puts one `WKWebView` in an off-screen borderless window of the size the `swiftc -O` build fits its content to (`.build/perf/sizes/`), loads `Benchmarks/web/<program>/index.html` (vanilla) or `react.html` (React 18.3.1 production builds from `Benchmarks/web/vendor/`), and drives the same step list. It turns off WebKit's window occlusion detection and hidden-page throttling through private preference keys, so `requestAnimationFrame` runs at 60 Hz off screen: the page measures a median frame interval of 17 ms (1 ms timer resolution) in every run.

`Sources/dui/PerfProbe.swift` holds the measurements all three share: the time since the process started (`sysctl` `KERN_PROC_PID` start time against `gettimeofday`), `proc_pid_rusage` `ri_phys_footprint`, `ri_lifetime_max_phys_footprint` and user plus system time.

The two React files were downloaded once from cdnjs (`https://cdnjs.cloudflare.com/ajax/libs/react/18.3.1/umd/react.production.min.js` and `.../react-dom/18.3.1/umd/react-dom.production.min.js`), checked for the `@license React` banner and the version string `18.3.1`, and are loaded only by the benchmark pages:

| File | Bytes | SHA-256 |
|---|---|---|
| `react.production.min.js` | 10,751 | `d949f1c3687aedadcedac85261865f29b17cd273997e7f6b2bfc53b2f9d4c4dd` |
| `react-dom.production.min.js` | 131,835 | `35f4f974f4b2bcd44da73963347f8952e341f83909e4498227d4e26b98f66f0d` |

### What each number is

- **Cold start to first frame:** from the kernel's process start time to the first frame. For the engine and the `swiftc -O` build, the end is the first run-loop entry after `LiveSnapshot`'s first `display()`, caught by a one-shot `CFRunLoopObserver`; it includes dyld, `NSApplication` setup, compiling (engine), building the view, the window and hosting view setup, and the draw. For the web, the end is the host receiving the page's message posted from a `MessageChannel` task queued inside the first `requestAnimationFrame` after the page's initial render (React: from a `useLayoutEffect` of the root), which runs after that frame's style, layout and paint in the WebContent process; it includes launching the WebContent, GPU and Networking processes.
- **First frame in a running process:** the same end, from just after `NSApplication` setup: compile plus everything after it for the engine, everything from creating the window for the `swiftc -O` build, and web view creation plus load for the web.
- **Warm first frame:** after the steps, the first instance is closed, 500 ms pass, and a second instance of the same program is shown in the same process: the engine compiles the source again and builds a new `LiveProgram`, the `swiftc -O` build creates a new `LiveSnapshot` of `ContentView()`, and the web host creates a second `WKWebView` with the same configuration and process pool and loads the page again (WebKit hands it a prewarmed WebContent process).
- **Press to frame:** for the engine and `swiftc -O`, `LiveSnapshot.measure`: from sending the mouse-up (or the first key) to the window, through two quiet 1 ms run-loop ticks, to the end of a forced `fit()` and `display()`. For the web, the host sends the same real `NSEvent` mouse and key events to the window, which WebKit forwards to the WebContent process, and the time runs from sending the mouse-up (or the first key) to the host receiving the page's message posted after the next painted frame (the first `requestAnimationFrame` after the last counted event, then a `MessageChannel` task), so it includes the wait for the next display refresh, up to 16.7 ms, and two process hops. The page also reports the time from its first DOM event of the gesture to a forced synchronous layout after the handlers ran (“page JS+layout”), a lower bound without paint, in whole milliseconds because WebKit coarsens `performance.now()` to 1 ms. Text is typed with real key events into a field that the host first clicks and selects, as `LiveSnapshot` does; toggles are clicks on the checkbox.
- **Longest stall:** the longest gap between 1 ms run-loop ticks of the host's main thread during the steps. The web host's main thread does almost nothing, so for the web the comparable figure is the page's longest event-loop gap, measured by a `MessageChannel` ping loop that runs from the gesture's first event to the painted frame.
- **Footprint:** `phys_footprint` after the first frame and after the steps, and the lifetime peak by the end of the steps. For the web it is the sum over the host and every `com.apple.WebKit.*` process that belongs to it (the WebContent process from `WKWebView`'s `_webProcessIdentifier`, the others started after the host, or attributed to it by `responsibility_get_pid_responsible_for_pid`); the peak is the sum of each process's own peak, which need not have happened at the same time. WindowServer memory is counted for no side.
- **CPU time:** user plus system time of the process (for the web, of all its processes) from launch to the first frame, and during the steps.
- **empty:** `Scripts/perf/programs/empty.swift` (`Color.clear` at 360×600) and `Benchmarks/web/empty/`, which load `perf.js` and, for React, both libraries and an empty root, give the fixed cost of a window for each side.

### Step lists

| Program | Window | Steps (`dui time` JSON) |
|---|---|---|
| `ui-dashboard.swift` | 560×677 | `[0, 1, 0, {"toggle": 0, "to": false}, {"type": 1, "text": "co"}]`: next period, flag the first row, next period, hide the chart, search “co” |
| `ui-rows.swift` | 360×6593 | `[0, {"type": 0, "text": "hello"}, {"toggle": 1, "to": true}]` |
| `ui-settings-form.swift` | 480×900 | `[{"type": 0, "text": "Ada"}, 0, {"toggle": 2, "to": true}, 1]` |
| `ui-editable-rows.swift` | 360×600 | `[0, {"toggle": 0, "to": true}, 0, {"toggle": 2, "to": false}]`: insert, toggle the new row, insert, toggle `Task 0` |
| `view-tree.swift` | 147×65608 | `[0, 0]` |
| `ui-animated-toggle.swift` | 360×1760 | `[0, 0, 0]` |

All lists but `ui-editable-rows` are the ones in `UIPerformanceTests.swift`; that file has none for `ui-editable-rows`, and delete and move are not driven, because `LiveSnapshot` has no swipe or drag step.

### Results

#### empty

|  | engine | swiftc -O | web vanilla | web React | engine / swiftc | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 91.7 | 79.5 | 369.5 | 369.2 | 1.15 | 0.25 | 0.25 |
| First frame in a running process, ms | 25.9 | 22.2 (spread 19%) | 268.9 | 267.2 | 1.16 | 0.10 | 0.10 |
| Warm first frame (second instance), ms | 11.2 (spread 88%) | 7.5 (spread 66%) | 74.8 (spread 25%) | 73.2 (spread 23%) | 1.48 | 0.15 | 0.15 |
| Press to frame, median of all steps of all runs, ms | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Press to frame, worst step of all runs, ms | n/a | n/a | n/a | n/a |  |  |  |
| Longest host main-thread stall, ms | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Longest page event-loop gap, ms | n/a | n/a | n/a | n/a | n/a | n/a | n/a |
| Footprint after first frame, MB | 11.5 | 10.0 | 63.7 | 66.7 | 1.15 | 0.18 | 0.17 |
| Footprint after steps, MB | 11.5 | 10.0 | 63.5 | 66.7 | 1.15 | 0.18 | 0.17 |
| Peak footprint by the end of the steps, MB | 11.6 | 10.1 | 64.1 | 67.5 | 1.15 | 0.18 | 0.17 |
| CPU time, launch to first frame, ms | 53.1 | 41.2 | 360.8 | 351.9 | 1.29 | 0.15 | 0.15 |
| CPU time during the steps, ms | 0.0 (spread 23%) | 0.0 (spread 16%) | 5.2 (spread 162%) | 5.1 (spread 94%) | 1.00 | 0.01 | 0.01 |

#### ui-animated-toggle

|  | engine | swiftc -O | web vanilla | web React | engine / swiftc | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 130.8 | 104.8 | 374.1 | 371.5 | 1.25 | 0.35 | 0.35 |
| First frame in a running process, ms | 61.9 | 43.9 | 271.0 | 270.8 | 1.41 | 0.23 | 0.23 |
| Warm first frame (second instance), ms | 35.2 (spread 53%) | 24.0 (spread 114%) | 78.9 (spread 21%) | 81.7 (spread 24%) | 1.47 | 0.45 | 0.43 |
| Press to frame, median of all steps of all runs, ms | 26.4 | 20.6 | 6.7 | 7.0 | 1.28 | 3.97 | 3.77 |
| Press to frame, worst step of all runs, ms | 34.0 | 23.0 | 24.0 | 24.3 |  |  |  |
| Longest host main-thread stall, ms | 17.5 (spread 17%) | 18.7 | 1.4 (spread 60%) | 1.3 | 0.93 | 12.92 | 13.08 |
| Longest page event-loop gap, ms | n/a | n/a | 4.0 (spread 75%) | 6.0 (spread 67%) | n/a | n/a | n/a |
| Footprint after first frame, MB | 23.1 | 17.8 | 79.9 | 87.9 | 1.30 | 0.29 | 0.26 |
| Footprint after steps, MB | 27.2 | 21.2 | 99.6 | 112.6 | 1.28 | 0.27 | 0.24 |
| Peak footprint by the end of the steps, MB | 27.2 | 21.2 | 100.0 | 113.3 | 1.28 | 0.27 | 0.24 |
| CPU time, launch to first frame, ms | 92.8 | 69.7 | 361.7 | 377.5 | 1.33 | 0.26 | 0.25 |
| CPU time during the steps, ms | 89.6 | 62.2 (spread 17%) | 57.3 (spread 23%) | 77.9 (spread 44%) | 1.44 | 1.56 | 1.15 |

Press to frame per step for ui-animated-toggle, ms:

| Step | engine median / worst | swiftc -O median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|
| 0 | 28.3 (spread 25%) / 34.0 | 21.4 / 23.0 | 14.4 (spread 86%) / 24.0 | 14.8 (spread 85%) / 24.3 | 4 (spread 75%) | 6 (spread 67%) |
| 1 | 18.7 (spread 17%) / 21.0 | 12.3 (spread 18%) / 12.9 | 6.0 (spread 29%) / 6.7 | 6.4 (spread 237%) / 19.1 | 1 (spread 100%) | 3 (spread 67%) |
| 2 | 26.4 (spread 27%) / 30.9 | 21.2 (spread 24%) / 22.0 | 6.4 (spread 81%) / 8.0 | 7.0 (spread 70%) / 9.8 | 2 (spread 100%) | 2 (spread 50%) |

#### ui-dashboard

|  | engine | swiftc -O | web vanilla | web React | engine / swiftc | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 320.4 | 273.5 | 369.5 | 375.7 | 1.17 | 0.87 | 0.85 |
| First frame in a running process, ms | 252.3 | 212.7 | 268.2 | 275.1 | 1.19 | 0.94 | 0.92 |
| Warm first frame (second instance), ms | 209.4 | 174.8 (spread 17%) | 82.9 (spread 22%) | 88.4 | 1.20 | 2.53 | 2.37 |
| Press to frame, median of all steps of all runs, ms | 22.1 | 15.4 | 14.5 | 15.9 | 1.43 | 1.53 | 1.39 |
| Press to frame, worst step of all runs, ms | 63.9 | 58.5 | 22.8 | 24.3 |  |  |  |
| Longest host main-thread stall, ms | 27.3 (spread 26%) | 29.3 (spread 20%) | 1.6 (spread 96%) | 1.5 (spread 208%) | 0.93 | 16.69 | 18.30 |
| Longest page event-loop gap, ms | n/a | n/a | 14.0 (spread 29%) | 16.0 (spread 44%) | n/a | n/a | n/a |
| Footprint after first frame, MB | 77.9 | 67.5 | 86.3 | 100.0 | 1.15 | 0.90 | 0.78 |
| Footprint after steps, MB | 67.1 | 59.3 | 120.7 | 139.7 | 1.13 | 0.56 | 0.48 |
| Peak footprint by the end of the steps, MB | 82.3 | 71.6 | 121.2 | 140.5 | 1.15 | 0.68 | 0.59 |
| CPU time, launch to first frame, ms | 316.0 | 266.1 | 384.2 | 408.3 | 1.19 | 0.82 | 0.77 |
| CPU time during the steps, ms | 259.0 | 220.6 | 132.4 (spread 22%) | 179.5 | 1.17 | 1.96 | 1.44 |

Press to frame per step for ui-dashboard, ms:

| Step | engine median / worst | swiftc -O median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|
| 0 | 24.6 / 25.9 | 29.2 / 30.0 | 14.3 (spread 91%) / 20.9 | 13.9 (spread 56%) / 19.0 | 4 (spread 100%) | 7 (spread 71%) |
| 1 | 22.1 / 23.1 | 10.2 (spread 25%) / 11.5 | 14.8 (spread 41%) / 19.6 | 19.7 (spread 26%) / 22.3 | 14 (spread 21%) | 15 (spread 53%) |
| 2 | 18.1 / 19.9 | 15.4 (spread 18%) / 16.5 | 16.1 (spread 72%) / 17.3 | 6.6 (spread 191%) / 15.9 | 1 (spread 100%) | 2 (spread 50%) |
| 3 | 17.3 / 18.3 | 14.9 (spread 18%) / 15.0 | 6.4 (spread 86%) / 7.8 | 6.6 (spread 32%) / 7.8 | 1 (spread 100%) | 2 (spread 50%) |
| 4 | 60.3 (spread 41%) / 63.9 | 56.2 (spread 38%) / 58.5 | 21.5 (spread 41%) / 22.8 | 19.7 (spread 37%) / 24.3 | 3 (spread 33%) | 5 (spread 40%) |

#### ui-editable-rows

|  | engine | swiftc -O | web vanilla | web React | engine / swiftc | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 227.0 | 207.5 | 367.2 | 373.3 | 1.09 | 0.62 | 0.61 |
| First frame in a running process, ms | 158.9 | 147.7 | 267.3 | 270.0 | 1.08 | 0.59 | 0.59 |
| Warm first frame (second instance), ms | 125.4 | 125.4 (spread 17%) | 80.9 (spread 22%) | 85.2 (spread 19%) | 1.00 | 1.55 | 1.47 |
| Press to frame, median of all steps of all runs, ms | 62.8 | 71.9 | 7.2 | 6.8 | 0.87 | 8.73 | 9.29 |
| Press to frame, worst step of all runs, ms | 80.0 | 77.9 | 25.5 | 27.0 |  |  |  |
| Longest host main-thread stall, ms | 71.7 | 72.9 | 2.0 (spread 76%) | 1.4 (spread 110%) | 0.98 | 35.97 | 50.32 |
| Longest page event-loop gap, ms | n/a | n/a | 2.0 (spread 150%) | 5.0 (spread 60%) | n/a | n/a | n/a |
| Footprint after first frame, MB | 34.5 | 32.3 | 74.5 | 84.1 | 1.07 | 0.46 | 0.41 |
| Footprint after steps, MB | 36.7 | 34.1 | 87.8 | 106.8 | 1.08 | 0.42 | 0.34 |
| Peak footprint by the end of the steps, MB | 36.7 | 34.1 | 88.5 | 107.6 | 1.08 | 0.42 | 0.34 |
| CPU time, launch to first frame, ms | 195.2 | 176.1 | 369.1 | 382.6 | 1.11 | 0.53 | 0.51 |
| CPU time during the steps, ms | 279.4 | 307.1 | 66.5 (spread 58%) | 102.3 (spread 34%) | 0.91 | 4.20 | 2.73 |

Press to frame per step for ui-editable-rows, ms:

| Step | engine median / worst | swiftc -O median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|
| 0 | 75.3 / 80.0 | 76.4 / 77.9 | 19.6 (spread 75%) / 25.5 | 14.9 (spread 113%) / 27.0 | 2 (spread 150%) | 5 (spread 60%) |
| 1 | 52.0 / 54.0 | 69.2 / 71.7 | 5.9 (spread 243%) / 19.5 | 6.2 (spread 31%) / 6.4 | 1 (spread 300%) | 2 (spread 50%) |
| 2 | 75.9 / 79.8 | 74.5 / 75.4 | 8.0 (spread 164%) / 20.1 | 7.0 (spread 63%) / 9.8 | 1 (spread 300%) | 2 (spread 50%) |
| 3 | 50.9 / 51.7 | 70.1 / 71.7 | 5.7 (spread 236%) / 15.6 | 6.2 (spread 272%) / 19.2 | 1 (spread 400%) | 1 (spread 300%) |

#### ui-rows

|  | engine | swiftc -O | web vanilla | web React | engine / swiftc | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 474.3 | 429.7 | 380.6 | 382.5 | 1.10 | 1.25 | 1.24 |
| First frame in a running process, ms | 407.6 | 370.1 | 276.6 | 279.4 | 1.10 | 1.47 | 1.46 |
| Warm first frame (second instance), ms | 383.1 | 346.7 | 84.8 (spread 21%) | 90.2 (spread 21%) | 1.10 | 4.52 | 4.25 |
| Press to frame, median of all steps of all runs, ms | 70.4 | 49.8 | 13.1 | 14.7 | 1.41 | 5.38 | 4.79 |
| Press to frame, worst step of all runs, ms | 82.7 | 73.6 | 28.2 | 30.7 |  |  |  |
| Longest host main-thread stall, ms | 73.4 | 68.2 | 2.2 (spread 121%) | 1.3 (spread 159%) | 1.08 | 33.96 | 55.20 |
| Longest page event-loop gap, ms | n/a | n/a | 2.0 (spread 200%) | 5.0 (spread 80%) | n/a | n/a | n/a |
| Footprint after first frame, MB | 103.7 | 94.0 | 147.7 | 163.2 | 1.10 | 0.70 | 0.64 |
| Footprint after steps, MB | 107.8 | 97.6 | 158.8 | 181.4 | 1.10 | 0.68 | 0.59 |
| Peak footprint by the end of the steps, MB | 107.8 | 97.6 | 159.2 | 182.6 | 1.10 | 0.68 | 0.59 |
| CPU time, launch to first frame, ms | 460.9 | 414.4 | 396.1 | 420.5 | 1.11 | 1.16 | 1.10 |
| CPU time during the steps, ms | 414.7 | 339.6 | 86.3 (spread 16%) | 141.9 (spread 26%) | 1.22 | 4.81 | 2.92 |

Press to frame per step for ui-rows, ms:

| Step | engine median / worst | swiftc -O median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|
| 0 | 81.1 / 82.7 | 72.0 / 73.6 | 19.5 (spread 66%) / 24.7 | 16.5 (spread 40%) / 18.7 | 2 (spread 200%) | 7 (spread 43%) |
| 1 | 70.4 / 71.4 | 49.8 / 51.8 | 14.6 (spread 127%) / 28.2 | 26.1 (spread 61%) / 30.7 | 5 (spread 80%) | 11 (spread 27%) |
| 2 | 52.2 / 54.8 | 30.2 (spread 16%) / 33.6 | 6.7 (spread 92%) / 8.7 | 6.4 (spread 62%) / 8.9 | 1 (spread 100%) | 1 |

#### ui-settings-form

|  | engine | swiftc -O | web vanilla | web React | engine / swiftc | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 179.3 | 162.2 | 373.1 | 373.5 | 1.11 | 0.48 | 0.48 |
| First frame in a running process, ms | 112.3 | 100.8 | 268.5 | 269.0 | 1.11 | 0.42 | 0.42 |
| Warm first frame (second instance), ms | 78.2 (spread 22%) | 66.1 (spread 39%) | 82.9 (spread 31%) | 87.3 | 1.18 | 0.94 | 0.90 |
| Press to frame, median of all steps of all runs, ms | 13.3 | 12.9 | 7.1 | 7.5 | 1.03 | 1.87 | 1.76 |
| Press to frame, worst step of all runs, ms | 43.3 | 36.5 | 26.3 | 28.7 |  |  |  |
| Longest host main-thread stall, ms | 17.2 (spread 106%) | 15.5 (spread 27%) | 1.3 (spread 121%) | 1.3 | 1.11 | 13.03 | 13.01 |
| Longest page event-loop gap, ms | n/a | n/a | 1.0 (spread 100%) | 4.0 (spread 25%) | n/a | n/a | n/a |
| Footprint after first frame, MB | 34.9 | 31.8 | 87.2 | 95.5 | 1.10 | 0.40 | 0.37 |
| Footprint after steps, MB | 39.6 | 36.3 | 106.3 | 121.4 | 1.09 | 0.37 | 0.33 |
| Peak footprint by the end of the steps, MB | 39.7 | 36.3 | 106.9 | 122.3 | 1.09 | 0.37 | 0.32 |
| CPU time, launch to first frame, ms | 153.4 | 133.0 | 370.0 | 391.6 | 1.15 | 0.41 | 0.39 |
| CPU time during the steps, ms | 153.2 | 137.4 | 84.6 (spread 31%) | 118.9 (spread 22%) | 1.11 | 1.81 | 1.29 |

Press to frame per step for ui-settings-form, ms:

| Step | engine median / worst | swiftc -O median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|
| 0 | 36.7 (spread 29%) / 43.3 | 35.1 / 36.5 | 17.1 (spread 90%) / 26.3 | 23.4 (spread 65%) / 28.7 | 3 (spread 33%) | 7 |
| 1 | 9.9 (spread 37%) / 12.3 | 10.7 (spread 50%) / 14.3 | 6.7 (spread 97%) / 8.8 | 6.4 (spread 32%) / 7.4 | 0 | 1 |
| 2 | 15.9 (spread 19%) / 17.3 | 13.0 (spread 18%) / 14.7 | 6.5 (spread 39%) / 8.0 | 7.6 (spread 38%) / 8.9 | 1 (spread 300%) | 1 (spread 100%) |
| 3 | 9.8 / 10.3 | 9.0 (spread 17%) / 9.8 | 6.8 (spread 44%) / 8.8 | 7.4 (spread 70%) / 10.5 | 0 | 1 (spread 100%) |

#### view-tree

|  | engine | swiftc -O | web vanilla | web React | engine / swiftc | engine / vanilla | engine / React |
|---|---|---|---|---|---|---|---|
| Cold start to first frame, ms | 1936.3 | 1802.2 | 443.9 | 437.7 | 1.07 | 4.36 | 4.42 |
| First frame in a running process, ms | 1866.7 | 1743.0 | 341.7 | 336.6 | 1.07 | 5.46 | 5.55 |
| Warm first frame (second instance), ms | 1945.4 | 1757.6 | 156.3 (spread 36%) | 143.0 | 1.11 | 12.45 | 13.60 |
| Press to frame, median of all steps of all runs, ms | 129.9 | 119.7 | 7.5 | 9.6 | 1.09 | 17.27 | 13.52 |
| Press to frame, worst step of all runs, ms | 135.6 | 122.9 | 21.6 | 27.8 |  |  |  |
| Longest host main-thread stall, ms | 88.0 | 94.5 | 1.3 (spread 19%) | 1.4 (spread 310%) | 0.93 | 65.32 | 64.89 |
| Longest page event-loop gap, ms | n/a | n/a | 1.0 | 7.0 (spread 114%) | n/a | n/a | n/a |
| Footprint after first frame, MB | 447.4 | 418.1 | 396.7 | 414.3 | 1.07 | 1.13 | 1.08 |
| Footprint after steps, MB | 450.2 | 419.0 | 397.9 | 420.5 | 1.07 | 1.13 | 1.07 |
| Peak footprint by the end of the steps, MB | 455.0 | 425.6 | 428.9 | 447.8 | 1.07 | 1.06 | 1.02 |
| CPU time, launch to first frame, ms | 2030.0 | 1900.9 | 573.3 | 631.3 | 1.07 | 3.54 | 3.22 |
| CPU time during the steps, ms | 654.1 | 615.8 | 35.7 (spread 74%) | 78.2 (spread 43%) | 1.06 | 18.31 | 8.36 |

Press to frame per step for view-tree, ms:

| Step | engine median / worst | swiftc -O median / worst | web vanilla median / worst | web React median / worst | vanilla page JS+layout | React page JS+layout |
|---|---|---|---|---|---|---|
| 0 | 130.5 / 135.6 | 121.0 / 122.9 | 15.0 (spread 132%) / 21.6 | 17.6 (spread 93%) / 27.8 | 1 | 7 (spread 71%) |
| 1 | 129.2 / 133.5 | 117.4 / 120.2 | 6.1 (spread 43%) / 8.0 | 6.6 (spread 44%) / 7.9 | 1 (spread 100%) | 3 (spread 33%) |

#### Cold start split, medians in ms

"Hosting setup" is the time from creating the window to the start of the measured draw, in which `NSHostingView` builds the SwiftUI graph; `LiveSnapshot.firstDraw` alone leaves it out.

| Program | engine: to main | app init | compile | build | hosting setup | draw | swiftc: to main | hosting setup | draw | vanilla: to main | web view init | load to paint | React: load to paint |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| empty | 11.3 (spread 30%) | 53.5 (spread 16%) | 2.26 (spread 23%) | 0.05 (spread 20%) | 22.1 | 1.2 | 5.7 (spread 25%) | 20.7 (spread 21%) | 1.2 (spread 36%) | 5.2 (spread 22%) | 30.2 | 238.4 | 236.7 |
| ui-animated-toggle | 11.3 (spread 24%) | 55.4 | 3.54 (spread 34%) | 0.38 | 52.6 | 5.4 (spread 32%) | 5.8 | 39.6 | 4.2 | 5.0 | 30.9 | 239.6 | 239.6 |
| ui-dashboard | 13.2 (spread 69%) | 53.9 | 5.71 (spread 35%) | 0.90 | 211.3 | 33.6 | 7.0 | 183.9 | 30.3 | 6.0 (spread 22%) | 30.7 | 237.2 | 245.2 |
| ui-editable-rows | 11.6 (spread 20%) | 53.5 (spread 22%) | 3.44 (spread 33%) | 0.86 | 104.3 | 49.4 | 6.0 | 98.4 | 48.2 | 5.2 (spread 16%) | 30.5 | 236.9 | 239.8 |
| ui-rows | 11.0 (spread 24%) | 52.3 | 3.08 (spread 31%) | 1.02 | 297.0 | 105.8 | 5.8 (spread 28%) | 270.2 | 100.6 | 5.1 (spread 26%) | 29.8 (spread 20%) | 246.3 | 247.9 |
| ui-settings-form | 11.2 | 51.7 | 4.30 | 0.37 (spread 33%) | 93.4 | 14.0 | 5.9 (spread 20%) | 86.4 | 14.4 (spread 26%) | 5.1 | 30.1 | 238.1 | 239.2 |
| view-tree | 13.4 (spread 28%) | 54.1 | 3.63 (spread 494%) | 2.81 (spread 26%) | 1359.5 | 500.0 | 6.6 (spread 19%) | 1262.4 | 487.1 | 6.0 (spread 24%) | 31.3 (spread 17%) | 310.8 | 305.9 |

#### Web footprint by process, medians in MB

| Program | variant | phase | Host | WebContent | GPU | Networking | sum |
|---|---|---|---|---|---|---|---|
| empty | web vanilla | first | 19.8 | 19.9 | 16.1 | 8.0 | 63.7 |
| empty | web vanilla | steps | 19.8 | 19.9 | 16.0 | 8.0 | 63.5 |
| empty | web React | first | 19.6 | 22.8 | 16.1 | 8.0 | 66.7 |
| empty | web React | steps | 19.6 | 22.8 | 15.9 | 8.0 | 66.7 |
| ui-animated-toggle | web vanilla | first | 19.8 | 34.1 | 18.2 | 7.8 | 79.9 |
| ui-animated-toggle | web vanilla | steps | 19.9 | 51.7 | 20.4 | 7.6 | 99.6 |
| ui-animated-toggle | web React | first | 19.8 | 41.8 | 18.2 | 8.1 | 87.9 |
| ui-animated-toggle | web React | steps | 19.9 | 64.6 | 20.4 | 7.9 | 112.6 |
| ui-dashboard | web vanilla | first | 19.8 | 38.4 | 20.2 | 7.9 | 86.3 |
| ui-dashboard | web vanilla | steps | 21.3 | 67.7 (spread 19%) | 24.4 (spread 15%) | 7.5 | 120.7 |
| ui-dashboard | web React | first | 19.9 | 51.9 | 20.1 | 8.0 | 100.0 |
| ui-dashboard | web React | steps | 21.3 | 85.5 | 24.2 | 7.7 | 139.7 |
| ui-editable-rows | web vanilla | first | 19.8 | 28.1 | 18.6 | 8.0 | 74.5 |
| ui-editable-rows | web vanilla | steps | 19.8 | 39.3 | 20.5 | 7.7 | 87.8 |
| ui-editable-rows | web React | first | 19.8 | 37.5 | 19.0 | 7.8 | 84.1 |
| ui-editable-rows | web React | steps | 19.9 | 57.9 | 21.3 | 7.5 | 106.8 |
| ui-rows | web vanilla | first | 19.9 | 94.8 | 25.2 | 7.7 | 147.7 |
| ui-rows | web vanilla | steps | 21.3 | 102.7 | 27.2 | 7.5 | 158.8 |
| ui-rows | web React | first | 19.8 | 110.0 | 25.2 | 8.2 | 163.2 |
| ui-rows | web React | steps | 21.2 | 125.3 | 27.2 | 8.0 | 181.4 |
| ui-settings-form | web vanilla | first | 19.7 | 40.5 | 19.0 | 7.9 | 87.2 |
| ui-settings-form | web vanilla | steps | 21.2 | 56.2 | 21.3 | 7.7 | 106.3 |
| ui-settings-form | web React | first | 19.8 | 48.7 | 19.1 | 7.9 | 95.5 |
| ui-settings-form | web React | steps | 21.3 | 71.9 | 20.4 | 7.6 | 121.4 |
| view-tree | web vanilla | first | 21.9 | 318.8 | 48.2 | 7.7 | 396.7 |
| view-tree | web vanilla | steps | 21.9 | 320.1 | 48.3 | 7.5 | 397.9 |
| view-tree | web React | first | 22.0 | 336.0 | 48.2 | 7.9 | 414.3 |
| view-tree | web React | steps | 22.0 | 342.8 | 48.4 | 7.6 | 420.5 |

### Where the update time goes

`Scripts/perf-baseline.sh profile` runs the step list once, then 200 more times in the same process (`dui perf --repeat 200`; the `swiftc -O` driver takes the count as its second argument), alternating typed text with an empty field, and attaches `xctrace record --template 'Time Profiler'` for 20 s once the repeats start. Only main-thread samples of the measured process count, at 1 ms; samples whose leaf is a kernel wait are idle and left out. Each busy sample goes to the first bucket in this order whose rule matches its stack: the harness's own `LiveSnapshot.fit()` before each click (outside the timed span); Swift Charts (any `Charts` frame); text (the frame nearest the leaf that belongs to a known framework is CoreText or UIFoundation); Core Animation commit and drawing (that nearest frame is QuartzCore, CoreGraphics, RenderBox or Metal; SwiftUI updates that run inside a CA commit handler count as SwiftUI, not here); the bridge's view bodies (`NodeView`, `renderView`, `ChildViews`, `InterpretedView`, `ProgramView` frames in `dui`); the `swiftc -O` program's own `body` getters; layout computation (SwiftUI `sizeThatFits`, `LayoutComputer`, `StackLayout`, placement and AppKit `NSISEngine` frames, which includes attribute updates that layout pulls lazily); the engine's `sharingUnchangedParts`; tree building in the VM (`makeView`, `takeViewResult`, `viewNode`, `viewArgument`); the VM running the action (`Machine.` and `Heap.` frames); publishing (`ProgramModel`, `ProgramSession`); SwiftUI and AttributeGraph update (any other SwiftUI, SwiftUICore or AttributeGraph frame); AppKit and the run loop; everything else. The last column leaves out the harness fit.

The `swiftc -O` build finds controls by the number each recorded control claimed when it appeared, not by position, so after the search filters the list, its `press(1)` finds no control; it skipped 10 of every 100 repeated steps (every other flag press), while the engine performed all of them.

#### engine-ui-dashboard

Main-thread samples at 1 ms: 7345, busy 7247, idle in the run loop 98.

| Bucket | Samples | % of busy | % of busy without the harness fit |
|---|---|---|---|
| SwiftUI and AttributeGraph update (AG, ViewGraph, AnyView, _ViewList, ForEach) | 2843 | 39.2 | 42.6 |
| Layout computation (SwiftUI sizeThatFits and placement, AppKit constraints) | 1996 | 27.5 | 29.9 |
| Harness: LiveSnapshot fit before each click (outside the timed span) | 570 | 7.9 |  |
| Core Animation commit and drawing | 470 | 6.5 | 7.0 |
| Text layout and drawing (CoreText) | 403 | 5.6 | 6.0 |
| AppKit event handling and run loop | 384 | 5.3 | 5.8 |
| Swift Charts | 175 | 2.4 | 2.6 |
| Engine: publishing (ProgramModel, ProgramSession) | 144 | 2.0 | 2.2 |
| Bridge view bodies (NodeView, renderView, ChildViews) | 116 | 1.6 | 1.7 |
| Engine: building the tree in the VM (makeView, takeViewResult, viewNode) | 71 | 1.0 | 1.1 |
| Engine: sharing unchanged subtrees | 36 | 0.5 | 0.5 |
| Engine: VM running the action (Machine.run, library calls) | 32 | 0.4 | 0.5 |
| Everything else | 7 | 0.1 | 0.1 |

#### engine-ui-rows

Main-thread samples at 1 ms: 12821, busy 12751, idle in the run loop 70.

| Bucket | Samples | % of busy | % of busy without the harness fit |
|---|---|---|---|
| Layout computation (SwiftUI sizeThatFits and placement, AppKit constraints) | 5477 | 43.0 | 45.5 |
| SwiftUI and AttributeGraph update (AG, ViewGraph, AnyView, _ViewList, ForEach) | 5454 | 42.8 | 45.3 |
| Harness: LiveSnapshot fit before each click (outside the timed span) | 707 | 5.5 |  |
| AppKit event handling and run loop | 343 | 2.7 | 2.8 |
| Core Animation commit and drawing | 317 | 2.5 | 2.6 |
| Text layout and drawing (CoreText) | 128 | 1.0 | 1.1 |
| Engine: publishing (ProgramModel, ProgramSession) | 124 | 1.0 | 1.0 |
| Engine: building the tree in the VM (makeView, takeViewResult, viewNode) | 90 | 0.7 | 0.7 |
| Engine: sharing unchanged subtrees | 60 | 0.5 | 0.5 |
| Engine: VM running the action (Machine.run, library calls) | 24 | 0.2 | 0.2 |
| Bridge view bodies (NodeView, renderView, ChildViews) | 18 | 0.1 | 0.1 |
| Everything else | 9 | 0.1 | 0.1 |

#### native-ui-dashboard

Main-thread samples at 1 ms: 6932, busy 6837, idle in the run loop 95.

| Bucket | Samples | % of busy | % of busy without the harness fit |
|---|---|---|---|
| SwiftUI and AttributeGraph update (AG, ViewGraph, AnyView, _ViewList, ForEach) | 2650 | 38.8 | 42.7 |
| Layout computation (SwiftUI sizeThatFits and placement, AppKit constraints) | 1953 | 28.6 | 31.5 |
| Harness: LiveSnapshot fit before each click (outside the timed span) | 632 | 9.2 |  |
| Core Animation commit and drawing | 520 | 7.6 | 8.4 |
| Text layout and drawing (CoreText) | 422 | 6.2 | 6.8 |
| AppKit event handling and run loop | 392 | 5.7 | 6.3 |
| Swift Charts | 199 | 2.9 | 3.2 |
| Program's own view bodies (swiftc build) | 64 | 0.9 | 1.0 |
| Everything else | 5 | 0.1 | 0.1 |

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
