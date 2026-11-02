# ViewSnapshot

Renders any SwiftUI view to a PNG, for tests and `dui render`. It uses AppKit, so it stays out of the engine targets. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `snapshotPNG(of:)`: returns PNG data.
- `writeSnapshot(of:toPath:)`: writes that PNG to a file.

## How it works

```mermaid
flowchart LR
    view["SwiftUI view"] --> light["Light appearance, white background"]
    light --> host["NSHostingView in an offscreen window"]
    host --> bitmap["Bitmap"]
    bitmap --> png["PNG"]
```

A view wider or taller than 8192 points returns no image, so a program cannot force a huge allocation.

It uses `NSHostingView` instead of `ImageRenderer`, because `ImageRenderer` cannot draw AppKit-backed controls such as buttons on macOS.

The conformance harness compiles this same file into each `swiftc` program, so both sides of a pixel comparison use identical rendering code.

## Files

- `ViewSnapshot.swift`: all of the above.
