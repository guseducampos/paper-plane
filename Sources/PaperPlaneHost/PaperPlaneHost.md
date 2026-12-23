# PaperPlaneHost

A minimal SwiftUI app that runs one interpreted program, or a batch, inside the iOS simulator, so scripts can check the engine on iOS. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `PaperPlaneHostApp`: a SwiftUI `App` with no UIKit code. It reads its request from the environment that `simctl launch` passes as `SIMCTL_CHILD_` variables.
- `PAPER_PLANE_MODE=view`: validates the program at `Documents/<PAPER_PLANE_PROGRAM>` (loading any colon-separated `.paperplane` paths from `PAPER_PLANE_PACKAGES`, passed by `Scripts/run-ios.sh --package`), connects its session through [PaperPlane](../PaperPlane/PaperPlane.md) with `makeProgramModel()`, shows it with `ProgramView` filling the safe area, and writes `log.txt` (`validated`, `first frame drawn`, any failure, `settled`, `done`), `diagnostics.txt` and `output.txt`, the program's `print` output, to `Documents/<PAPER_PLANE_RESULTS>`.
- `PAPER_PLANE_STEPS`: with `view`, a JSON list of steps that `IOSDriver` runs after the first frame, waiting for the script's screenshot of each frame; `output.txt` is written after the last step.
- Links: `log.txt` records `link handed to the host: <url>` for every URL a program's link hands to `ProgramView(openURL:)`; the host opens nothing.
- SDK version: `Scripts/ios-common.sh` links the app with the simulator SDK's version recorded, as a `swiftc` build records it, and refuses an app that records another, because SwiftUI picks behavior by that version: with the deployment target recorded, iOS 27 drew horizontal bar chart labels, text in a medium-detent sheet and other details as iOS 26 did.
- Failures: `log.txt` records the model's failure, which includes a failure the bridge reports, such as `tooManyPresentations`.
- `PAPER_PLANE_MODE=batch`: `PAPER_PLANE_PROGRAM` names a list of files next to it; each runs to its end, as `paperplane run` does, and its output and status go to `<name>.out` and `<name>.status`. A file `<name>.location` beside a program holds its location fixture from `Conformance/capability-fixtures.json`, which grants that program a `FixedLocationProvider`; the script runs the macOS reference with the same fixture in `PAPER_PLANE_LOCATION`. A file `<name>.host` holds the JSON of its entry in `Conformance/host-fixtures.json` and grants `HostData` and `Host` the same way. A program with neither file is denied, as without a grant.
- `PAPER_PLANE_MODE=bench`: `PAPER_PLANE_PROGRAM` names a list of files; each is compiled 20 times and run 5 times, and the medians go to `log.txt`.

`Scripts/test-ios.sh resources` shows each program in `Scripts/host-resources` once in the plain app and once after copying that folder's `Localizable.strings`, compiled asset catalog and image into the `.app`, and checks that the first frame and the sorted output are the same, so a program cannot reach the host app's resources on iOS either.

`Scripts/test-ios.sh extreme` shows each program in `Scripts/ios-programs/extreme.txt` in `view` mode and checks that it draws within 40 seconds, or stops with the failure the list names.

The app builds for macOS too, so the plain `swift build` covers it, but only the iOS simulator uses it. `Scripts/run-ios.sh` and `Scripts/test-ios.sh` assemble its `.app` bundle.

## How it works

```mermaid
flowchart LR
    script["Scripts/test-ios.sh"] -->|"copies programs into Documents"| container["app data container"]
    script -->|"simctl launch with PAPER_PLANE_ variables"| app["PaperPlaneHost"]
    app --> engine["Engine and EngineSwiftUI"]
    app -->|"log, output, status files"| container
    container --> script
```

## Files

- `HostApp.swift`: the app, its three modes and the result log.
