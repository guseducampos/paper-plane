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
