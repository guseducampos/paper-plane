# ConformanceTests

The definition of correct. Every program in `Conformance/Accepted`, `Trapping`, `Rendered` and `Rejected` is run by the engine and compared with `swiftc`. A file directly under `Conformance/` is not scanned. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

A Swift Testing target, run with `swift test --filter ConformanceTests`. A failure names the program that failed.

## How it works

```mermaid
flowchart TD
    program["Program in Conformance/"] --> cache{"Cached swiftc result?"}
    cache -->|"no"| swiftc["Compile and run with swiftc"]
    swiftc --> store["Store in .build/conformance-cache"]
    store --> compare["Compare"]
    cache -->|"yes"| compare
    program --> engine["Run with Engine"]
    engine --> compare
    compare --> verdict["Pass or named failure"]
```

| Directory | Requirement |
|---|---|
| `Accepted/<area>/` | `swiftc` exits 0, the engine completes, and stdout is byte-identical. Programs over a `Set` or `Dictionary` print only results that do not depend on iteration order, which Swift leaves undefined and changes from one process to the next: sorted elements, counts, membership, or collections of one element |
| `Trapping/` | Both trap, with identical stdout before the trap |
| `Rendered/` | Both build `ContentView`, print the same output, and their PNGs are byte-identical. When they differ, both images are saved in `.build/rendered-failures/`. `Rendered/Apps/Small` and `Rendered/Apps/Complex` hold whole app screens, written as an agent would write them, that measure how much of ordinary SwiftUI the engine covers; the interactive `app-` programs click, toggle and type through the same kind of screens. `Rendered/Apps/Agent` holds programs written by a separate agent that knew nothing about the engine, following Apple's SwiftUI guidance that ships with Xcode; `trivia.swift` is its output with only its two `keyboardShortcut` lines removed, which the engine leaves out for safety, and `app-agent-trivia.swift` plays it. Lines that Apple's Charts framework logs to stdout while drawing, starting with `Charts: `, are dropped from the `swiftc` output first, because the engine draws in the test process and its copy of them is never compared. Interactive programs and the UI timing check drop them the same way. Every image except `vstack-empty.swift` must show visible ink |
| `Rendered/Apps/Examples/` | As `Rendered/`: first screens of the apps in `Examples/`; `Interactive/example-*.swift` plays their main flows, the fetching ones from a copy that reads the same JSON from a literal |
| `Rendered/Tabs/` | As `Rendered/`: `TabView` is SwiftUI's own in both builds |
| `Rendered/Navigation/` | As `Rendered/`. The engine draws these with its navigation bar hidden, because a `swiftc` build's borderless test window shows no navigation chrome; everything below the bar is compared, the same for every interactive program |
| `Rendered/Pickers/`, `Rendered/Lists/` | As `Rendered/`: `Picker`, `List(selection:)`, with one selected row or a `Set` of them, and `TabView(selection:)` are SwiftUI's own in both builds, over tags of every supported selection type |
| `Rendered/Collections/` | As `Rendered/`: views built from sets and dictionaries, which show only order-independent results |
| `Rendered/Dates/` | As `Rendered/`: date pickers in every macOS style, `Text(_:style:)` with `.date` and `.time`, `Text(_:format:)` and formatted dates, all from fixed dates. A rendered or interactive program that reads the clock, through `Date()`, `.now`, `timeIntervalSinceNow`, `isDateInToday` and its siblings, a relative format or a ticking text style, fails with a message asking for a fixed date, because its cached `swiftc` image would be stale |
| `Rendered/Presentations/` | As `Rendered/`, with every presentation closed: a `swiftc` build's open sheet or alert is a window of its own, which a snapshot does not hold |
| `Accepted/json/` | As `Accepted/`: decoding literal JSON, with every kind of field, keys, strategies, defaults and each `DecodingError` case a `catch` can tell apart, and `localizedDescription` |
| `Accepted/network/` | As `Accepted/`: `URL`, `URLRequest`, `URLQueryItem` and `URLError` values, never a request |
| `Accepted/geometry/` | As `Accepted/`: `CGPoint`, `CGSize` and `CGRect`, their members, equality and printing, including negative sizes, the null rect and extreme values |
| `Rendered/Drawing/` | As `Rendered/`: paths built with every call, from loops and helpers, strokes with `StrokeStyle`, trims, custom `Shape` structs, shapes passed through every API that takes one, and chart line styles. The engine draws custom shapes with the session still open, through `evaluateRootView(_:drawing:)`, and a shape that fails to draw fails the test |
| `Accepted/classes/` | As `Accepted/`: classes as references, sharing, `===`, objects in arrays, optionals and structs, statics, initializers and async methods of a `@MainActor` class. Views that hold `@Observable` objects, with `@Bindable` and `@Environment(Type.self)`, are compared by the interactive `observable-` programs |
| `Accepted/errors/`, `Accepted/async/` | As `Accepted/`. Async programs await in top-level code, which the engine runs on a virtual clock; their sleeps are tens of milliseconds apart and they print only results that do not depend on timing, so a `swiftc` build's real clock gives the same order |
| `Interactive/` | After each step in `interactions.json`, images are byte-identical, a toggle or typing step reached its value in the engine, and at the end output matches, nothing leaks, and the view has changed. When an image differs, both are saved in `.build/rendered-failures/` |
| `Rejected/` | The engine refuses it with the expected code and line, and prints nothing |

`Rejected/expectations.json` lists one entry per program with `file`, `code`, `line` and `swiftcAccepts`. It must match the files on disk exactly. `swiftcAccepts` is checked too, so the suite separates valid Swift outside the engine's scope from invalid Swift, and neither can go stale.

A UI performance test runs each program in `uiBudgets` from `Benchmarks/` both ways, each in its own process (`dui time` for the engine), with real clicks and key events, and times the first frame, each step until its frame is drawn, and the longest main-thread stall. The engine may be slower than `swiftc` by each budget's ratio plus 20 ms, and its longest stall has a fixed cap, so a freeze fails even when `swiftc` is fast. Each side gets up to three tries, stopping at the first that passes, and keeps its fastest time for each measure, because parallel `swiftc` builds and other apps load the machine. Running both sides as child processes keeps other tests' main-thread work out of the timings. A typing step sends all its keys in one run-loop turn on both sides, so its first gap adds up every key's handling and its stall is stricter than one key's. Under `swift test` both sides are unoptimized: `dui` is a debug build and the `swiftc` build has no `-O`. The ratios are set for those builds, so they absorb debug overhead in the VM and bridge, and a slowdown that only shows in release can stay inside them. `dui bench` gives the release numbers. It shares the serialized "Live windows" suite with the interactive test, so the two never open windows at the same time.

Programs in a folder named `System-X.Y`, such as `Rendered/System-27.1`, use APIs introduced in that system version and are skipped on an older host, where neither `swiftc` nor the engine accepts them. A separate test sweeps the generated APIs within a budget of 15,000 draws, and fails if the budget runs out or a draw produces no image. Each number parameter gets extreme values, with both `Bool` values, with defaults left out, alone and inside a `Grid`, in a fixed 400 by 400 window. Each value parameter gets a sample of three values, drawn once at 100 by 100. A binding or range parameter gets extreme values, and empty ranges such as `0...0`, with one style. Chart content is drawn inside a `Chart`; a chart modifier's receiver rotates between a `PointMark`, a `BarMark` and a `LineMark`, and a Charts view modifier gets a `Chart`. Each number gets two draws, and each plottable gets eight extreme values, numbers and strings, drawn once, with the rest of its group set to the same type. A crash in SwiftUI takes the whole test run down, which is the failure: it means the API needs a limit or a place on the generator's safety list.

The extreme view test draws fixed programs with extreme arguments and deeply nested containers, and fails when one takes over 3 seconds to draw, because some AppKit-backed containers lay out in exponential time when nested.

## Adding a check

To compare any behavior with `swiftc`, add a file and run the suite. Do not run `swiftc` by hand.

- Accepted or trapping: add a `.swift` file. It must compile as a single file with `-swift-version 6`.
- Rendered: add a `.swift` file that declares `struct ContentView: View`. The harness adds the snapshot code when it compiles with `swiftc`.
- Interactive: add a `.swift` file and an entry in `interactions.json`. A step is a number, which clicks that button, `{"doubleClick": n}`, which double-clicks it, `{"hold": n, "seconds": 0.8}`, which holds the mouse down on it, `{"toggle": n, "to": true}`, which clicks that toggle and records the value it should reach, `{"type": n, "text": "abc"}`, which replaces the field's text by typing and, for a field with a number format, checks the value only through images and output, or `{"submit": n}`, which clicks into that field and presses Return. A view with `onTapGesture` or `onLongPressGesture`, and one with `onSubmit`, counts as a button, because the `swiftc` build renames those modifiers to recording ones and the engine's bridge decorates them as actions. Animations are disabled in both builds, so each image is the settled frame, and a program must settle: an animation that repeats forever belongs in a live test. That the engine carries an animation at all is checked by a live test that draws a frame right after a step with animations on. The first image is taken once the engine is idle, and for a program with tasks once no task is alive in three checks 5 ms apart, because SwiftUI starts a `.task` after the first frame; the `swiftc` build settles its run loop for 20 ms before each image, so task sleeps in interactive programs stay a few milliseconds long. Both builds get real mouse and key events, so the engine side goes through the generated bridge, the model's queue and sliced handling. Buttons and bindings are numbered separately, by their position in the current tree. In `swiftc` builds a control takes its number when its body first runs and keeps it, while the engine numbers by current position. So remove only the last control, never insert one before an existing one, and never replace a control with another in one step, because the new one claims a number before the old one frees its own. Spelling correction, text replacement and smart punctuation are turned off while typing. A program that uses `NavigationLink` gets `RecordingNavigationLink` in its `swiftc` build, numbered with the buttons. The engine numbers only what a person can reach: every level of a navigation stack, root first, as a `swiftc` build keeps covered screens alive, and not the bar, which a `swiftc` build never shows, so pushing and popping is compared through links and `dismiss()`, not the back button. A `swiftc` build numbers the buttons in toolbar items without showing them, so interactive programs leave buttons out of toolbars. A live test shows a program with a crowded bar: it clicks toolbar items and the back button through their engine ids, checks the back button stays inside the window with a long title and twelve wide items, and checks the host window's title and toolbar stay empty.
- Rejected: add a `.swift` file and an entry in `expectations.json`.
- UI performance: add a program to `Benchmarks/` and a `UIBudget` in `UIPerformanceTests.swift`. Every step must change the view. Set ratios from measured runs with room for a busy machine, because the check is for large slowdowns and freezes, not small ones.

## Details

- **Cache:** binaries are keyed by a SHA-256 of the source, flavor and `swiftc --version`, and each binary's output and image are kept per build of the operating system, time zone and locale, because rendered images come from the system's SwiftUI and dates format by zone and locale. A warm run takes seconds.
- **Trap output:** a trapping binary loses buffered stdout, so trapping programs are compiled with unbuffered stdout. The program files stay clean.
- **Rejection verdict:** judged with `-emit-sil`, because `-typecheck` misses missing-return errors.
- **Concurrency:** `max(2, min(cores, 8))` `swiftc` processes run at once.

## Files

- `ConformanceTests.swift`: the harness. Programs live in `Conformance/` at the repo root.
- `NavigationLiveTests.swift`: the live tests of a crowded navigation bar, of switching tabs, and of typing into the search field, which also checks that a program with tabs, a title, a search field and a pushed screen leaves the host window's title and toolbar empty.
- `SelectionLiveTests.swift`: the live tests that click a segment and a radio button of a `Picker`, rows of a `List` selecting one row or a `Set` of rows, and that open and close a sheet, an alert, a confirmation dialog and a popover through their buttons and the dimmed layer, and check the output SwiftUI's documented semantics give, a sheet's state starting fresh, the host window staying without a sheet, a child window, a title or a toolbar, a popover presented from a small root view covering the whole frame a host gives the program. A test that a sheet opens without moving the root view in a host that places it at the top leading corner is disabled, because it fails; see `Docs/Pending.md`.
- `DateLiveTests.swift`: the live tests that click date pickers in every style and check that only their own overlay panel opens and closes again, that a date written to the picker's binding reaches the program, and that timer, relative and offset date texts tick without stalling the main thread.
- `HostSafetyLiveTests.swift`: the live tests that right-click selectable text holding a Markdown link and check that its context menu offers no item that opens a link, and that a grouped `Form` of the largest allowed size draws within the stall cap while one with more rows stops with `formTooLarge`.
- `AsyncImageLiveTests.swift`: the live test that draws two `AsyncImage`s with a stub transport, and checks that the allowed one loads through the program's policy and transport and the refused one keeps its placeholder and records a refusal.
- `TaskLiveTests.swift`: the live tests that a `.task` starts with its view, ticks on the host clock and is cancelled when its view leaves, that a stopped program shows its failure notice inside its bounds and reports the failure to the host, and that every SwiftUI task of a program that stops ends.
- `UIPerformanceTests.swift`: the UI budgets and their check, the timing parser, a check that `dui` records the installed SDK, and tests of how the bridge shares unchanged subtrees, notifies and redraws.
