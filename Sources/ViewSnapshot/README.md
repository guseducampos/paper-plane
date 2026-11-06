# ViewSnapshot

Renders any SwiftUI view to a PNG, for tests and `dui render`. It uses AppKit, so it stays out of the engine targets. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `snapshotPNG(of:)`: returns PNG data.
- `writeSnapshot(of:toPath:)`: writes that PNG to a file.
- `LiveSnapshot`: keeps a view alive across interaction steps and takes an image after each one. A step is an `InteractionStep`: a press, a toggle, or text typed into a field. Each `LiveSnapshot` has its own window, ordered front at a position off every screen, because SwiftUI only runs a control's own event handling in a window that is on screen. A press is a mouse click at the control's center, a toggle a click on its checkbox, and typing a click into the field, select all, real key events, and then ending editing so no caret is drawn. `finish()` closes the window.
- `LiveSnapshot.begin(_:)`: sends a step's events and returns the instant just before the one that triggers the program, the mouse-up of a click or the first key, without waiting afterwards.
- `LiveSnapshot.measure(_:limit:isBusy:)`: times one step from its triggering event until the new frame is drawn, and records the longest main-thread stall. It waits in 1 ms sleeps until `isBusy` is false for two wake-ups in a row, then forces a layout and a draw. `firstDraw` is the time of the first layout and draw. `writeInteractionTimings(of:steps:)` prints these timings, so a `swiftc` build reports the same numbers as the engine.
- `FrameReporter` and `ControlFrames`: an invisible background that records a control's frame, so a step knows where to click. Accessibility gives no elements in a test process, so it cannot locate controls.
- `RecordingButton`, `RecordingToggle` and `RecordingTextField`: stand in for the controls in `swiftc` test builds. Each renders the real control through the same initializer the program used, with a `FrameReporter` numbered in the order controls appear, buttons apart from bindings.

## How it works

```mermaid
flowchart LR
    view["SwiftUI view"] --> light["Light appearance, white background"]
    light --> host["NSHostingView in one shared offscreen window, or its own window for LiveSnapshot"]
    host --> bitmap["Bitmap"]
    bitmap --> png["PNG"]
```

A view wider or taller than 8192 points, or over 16 million square points, returns no image, so a program cannot force a huge allocation. `snapshotPNG(of:inFixedSize:)` draws at a fixed size instead, which is how a real window behaves, and the sweep test uses it.

It uses `NSHostingView` instead of `ImageRenderer`, because `ImageRenderer` cannot draw AppKit-backed controls such as buttons on macOS.

The conformance harness compiles this same file into each `swiftc` program, so both sides of a pixel comparison use identical rendering code.

## Files

- `ViewSnapshot.swift`: all of the above.
