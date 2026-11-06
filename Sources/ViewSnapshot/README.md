# ViewSnapshot

Renders any SwiftUI view to a PNG, for tests and `dui render`. It uses AppKit, so it stays out of the engine targets. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `snapshotPNG(of:)`: returns PNG data.
- `writeSnapshot(of:toPath:)`: writes that PNG to a file.
- `LiveSnapshot`: keeps a view alive across interaction steps and takes an image after each one. A step is an `InteractionStep`: a press, a toggle set to a value, or text typed into a field. Each `LiveSnapshot` has its own window, so a test that awaits between steps cannot lose its view to other drawing, and `finish()` closes it.
- `RecordingButton`: stands in for `Button` in `swiftc` test builds, recording each action and rendering a real `Button`. Offscreen, SwiftUI does not run a real button's internals, so a synthetic click cannot reach it.
- `RecordingToggle` and `RecordingTextField`: stand in for the controls that take a binding, recording each binding and rendering the real control through the same initializer. Bindings are numbered apart from buttons.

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
