# bindgen

The one command that regenerates the SwiftUI bindings. Run it from the repo root. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

The `bindgen` executable:

```sh
swift run bindgen
```

## How it works

```mermaid
flowchart LR
    xcrun["xcrun finds the SDK"] --> tool["bindgen"]
    tool --> generator["BindingGenerator"]
    generator --> files["Generated Swift files"]
```

It prints how many APIs it read and how many are callable. Rerun it after an Xcode update: `BindingGeneratorTests` fails when the generated files no longer match the current SDK.

It runs at development time only. Generated files are committed, and nothing reads a `.swiftinterface` while the app runs.

## Files

- `main.swift`: all of the above.
