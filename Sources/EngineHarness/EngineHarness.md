# EngineHarness

Hosts a running program in a live window for tests and `paperplane`, the way a host app would show it, and times real interactions. The window fits the program, or a fixed `hostFrame` when a test needs the program placed in a larger frame, as a host does, with a `hostAlignment` for a host that does not center it. It uses AppKit through `ViewSnapshot`, so engine targets must not depend on it. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `LiveProgram`: a `ProgramSession` behind a `ProgramModel` and `ProgramView`, shown in a `LiveSnapshot` window. The model gets the session's `updates`, so it renders once per SwiftUI update, inside SwiftUI's pass, as a host app does. Each control reports its frame under its engine id, so a step clicks or types into the same control a host user would. The model takes each batch's transaction from the session, so `withAnimation` reaches SwiftUI. Animations are disabled unless it is made with `animates: true`, as in `LiveSnapshot`; then `performTimed` and `animationSamples(after:)` take the same samples a `swiftc` build's `writeInteractiveSnapshots` takes.
- `LiveProgram(_:animates:showsNavigationBars:)`: hiding navigation bars is how comparisons with `swiftc` draw a program.
- `LiveProgram.perform(_:onControl:)` and `frame(ofControl:isAction:)`: a step on a control named by its engine id, such as a toolbar item or the back button, which interactive numbering leaves out; `windowTitle`, `windowHasToolbar` and `windowHasSheetOrChild` show whether a program reached its window.
- `LiveProgram.click(at:)`: a real click at a point in the window, for a control whose parts a step cannot name, such as one segment of a `Picker`.
- `waitUntilIdle` always sleeps 1 ms before its first check. A step's nested run loops run inside a main-queue job, where the main queue does not drain, so work queued with `DispatchQueue.main.async`, such as closing a lazy row turn, waits until the test suspends; when the model settled inside the step, the next step's rows counted against the same 4 ms turn and were deferred.
- Tasks: `LiveProgram` calls [PaperPlane](../PaperPlane/PaperPlane.md)'s `makeProgramModel()` to connect task callbacks and count live tasks, and `waitUntilIdle` waits until the model is idle and no task is alive, three checks 5 ms apart in a row, because SwiftUI starts a `.task` after the first frame; a program whose tasks never end therefore never settles, and its wait fails at the limit.
- `LiveProgram.firstFrame`: the time to run the program, build its root view and draw it for the first time.
- `LiveProgram.measure(_:)`: sends one real step and returns an `InteractionTiming`. `total` runs from the event that triggers the program until the new frame is drawn. `longestStall` is the longest time the main thread went without returning to the run loop, which is what a person sees as a freeze.
- `timeSteps(of:steps:report:)`: shows a program, times its first frame and each step, and reports one line per measure in the same format as a `swiftc` timing build, then a line with the step's root renders, the updates rendered in a pass and outside one, and the in-pass renders that finished in slices. It fails if a step finds no control, leaves the view unchanged, or the session leaks. `paperplane time` runs it in its own process.
- `EngineControls`: finds the control a step means, by position in the tree, among the arguments `ViewNode.argumentsShownToTheUser` lists. A formatted field's `Int` or `Double` binding counts as a field, as `RecordingTextField` numbers it in a `swiftc` build, while number bindings of sliders and steppers do not.
- `ConformancePackages`: the fixture packages under `Conformance/Packages` that a program imports. `input(for:packages:)` reads them as `SourceFile`s of their module with the program as `main.swift`, and loads the resources of a fixture whose target folder `moduleHasResources` finds resources in, throwing `ConformancePackageResourceFailure` on any loader issue, so the conformance and engine tests compile a package program the same way.
- `InteractionStep` decoding from the JSON form that `interactions.json` uses. A double click, a held press and a submit find their control the same way as a press, a press and typing do.

## How it works

```mermaid
flowchart LR
    event["Real click or key event"] --> model["ProgramModel queues the event"]
    model --> session["ProgramSession runs it in slices"]
    session --> node["New ViewNode"]
    node --> swiftui["SwiftUI updates and lays out"]
    swiftui --> draw["Forced draw ends the timing"]
```

`measure` waits in 1 ms sleeps on the main actor and records the longest gap between two wake-ups. It stops after two quiet wake-ups with the model idle, so SwiftUI has applied the change, and then forces a layout and a draw, which counts as one more stall.

## Test windows and timing

Share one offscreen window for snapshots. Creating thousands of windows can freeze the display through WindowServer. Only `LiveSnapshot` needs a separate window per interactive program or timed UI run, ordered front offscreen to receive events. Force a light appearance and an opaque background for pixel tests. Keep `ViewSnapshot.swift` free of engine imports because the harness compiles it into every reference program. Drive live engine sessions here.

A nested run loop inside a main-queue job cannot drain the main queue. Keep the initial sleep in `LiveProgram.waitUntilIdle` so pending work can close the lazy row turn. Otherwise two scroll steps can share one 4 ms budget and defer rows.

Measure compute limits with thread CPU time, including `CompileTimings.cpuTime` for compilation. Measure stalls with `longestMainThreadGap`, which also counts observed blocking while main-queue work waits. A busy machine once produced timer gaps up to 206 ms with only 13 ms of CPU use. Keep an eightfold margin for thresholds calibrated within the same test.

## Files

- `LiveProgram.swift`: all of the above, including the `scroll` step, which `InteractionStep` decodes from `{"scroll": points}`, and the `rowAction` step, from `{"rowAction": row}`, the lazy row handlers it gives the model, the turn limits of its session (`lazyRowLimits`, `.standard` unless the caller passes another; the interactive conformance harness passes `.stepsOnly`, because a debug build defers rows on the clock that a release build does not), `largestScrolledContentHeight`, the document height of the tallest scroll view in the window, such as a `List`'s table, and `controlTree`, the model's tree with the rows built on demand spliced in, which control lookup and binding checks read because scrolling runs no render. `timeSteps` prints the lazy row statistics of every step, and fails a step that changed nothing, which for a scroll step means it changed nothing and built no row. A program with a `GeometryReader` must be settled in three checks 5 ms apart, as one with tasks, so the size its first frame reports is drawn before an image is taken.
- `ConformancePackages.swift`: `ConformancePackages`.
- `SettledDrawing.swift`: `drawSettled(_:_:)`, which draws a session's tree, writes the sizes its `GeometryReader`s reported, rebuilds and draws again, up to `maximumSettlingDraws`, 16 draws, four more than `maximumCostlyContainerNesting` because each nested reader builds its content one draw after it is measured, for snapshots in the rendered conformance test and `paperplane render`. Each draw gets a recorder for layout stops, which `InterpretedView(recordLayoutStop:)` passes to the bridge, and the result's `layoutStop` holds the first, so `paperplane render` and the rendered conformance test fail on an adaptive grid given too much room, as a live program stops. It gives the session unlimited lazy row turns, so every visible row is built in one draw, and closes the session's shape pass and lazy row turn after each draw with `finishShapePass` and `finishLazyRowTurn`, because the draws run without the main queue turning, so each settling draw gets the shape budget a live layout pass gets.
