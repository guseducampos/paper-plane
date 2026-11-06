# EngineHarness

Hosts a running program in a live window for tests and `dui bench`, the way a host app would show it, and times real interactions. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `LiveProgram`: a `ProgramSession` behind a `ProgramModel` and `ProgramView`, shown in a `LiveSnapshot` window. Each control reports its frame under its engine id, so a step clicks or types into the same control a host user would.
- `LiveProgram.firstFrame`: the time to run the program, build its root view and draw it for the first time.
- `LiveProgram.measure(_:)`: sends one real step and returns an `InteractionTiming`. `total` runs from the event that triggers the program until the new frame is drawn. `longestStall` is the longest time the main thread went without returning to the run loop, which is what a person sees as a freeze.
- `engineControlKey(for:in:)` and its helpers: find the control a step means, by position in the tree.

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

## Files

- `LiveProgram.swift`: all of the above.
