# DUIHost

A minimal SwiftUI app that runs one interpreted program, or a batch, inside the iOS simulator, so scripts can check the engine on iOS. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `DUIHostApp`: a SwiftUI `App` with no UIKit code. It reads its request from the environment that `simctl launch` passes as `SIMCTL_CHILD_` variables.
- `DUI_MODE=view`: validates the program at `Documents/<DUI_PROGRAM>`, shows it with `ProgramView` filling the safe area, and writes `log.txt` (`validated`, `first frame drawn`, any failure, `settled`, `done`), `diagnostics.txt` and `output.txt`, the program's `print` output, to `Documents/<DUI_RESULTS>`.
- `DUI_STEPS`: with `view`, a JSON list of steps that `IOSDriver` runs after the first frame, waiting for the script's screenshot of each frame; `output.txt` is written after the last step.
- Failures: `log.txt` records the model's failure, which includes a failure the bridge reports, such as `tooManyPresentations`.
- `DUI_MODE=batch`: `DUI_PROGRAM` names a list of files next to it; each runs to its end, as `dui run` does, and its output and status go to `<name>.out` and `<name>.status`.
- `DUI_MODE=bench`: `DUI_PROGRAM` names a list of files; each is compiled 20 times and run 5 times, and the medians go to `log.txt`.

`Scripts/test-ios.sh extreme` shows each program in `Scripts/ios-programs/extreme.txt` in `view` mode and checks that it draws within 40 seconds, or stops with the failure the list names.

The app builds for macOS too, so the plain `swift build` covers it, but only the iOS simulator uses it. `Scripts/run-ios.sh` and `Scripts/test-ios.sh` assemble its `.app` bundle.

## How it works

```mermaid
flowchart LR
    script["Scripts/test-ios.sh"] -->|"copies programs into Documents"| container["app data container"]
    script -->|"simctl launch with DUI_ variables"| app["DUIHost"]
    app --> engine["Engine and EngineSwiftUI"]
    app -->|"log, output, status files"| container
    container --> script
```

## Files

- `HostApp.swift`: the app, its three modes and the result log.
