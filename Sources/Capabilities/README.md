# Capabilities

The stub module that generated programs import to reach host capabilities. It is real Swift, so a program the engine accepts also compiles with `swiftc`, as `AGENTS.md` requires. The engine never interprets this module: `EngineResolve` declares the same surface in `ResolveCapabilities.swift`, and `capabilityInterfaceMatchesTheStub` in `Tests/EngineTests/CapabilityTests.swift` fails when the two disagree. See the [architecture overview](../../Docs/Architecture.md).

One module holds every capability, so a program writes one import, `import Capabilities`, whatever it uses.

## What it builds

- `Location`: `Location.current()`, an async throwing call on the main actor that returns a `Location.Fix` with a `Location.Coordinate` (`latitude`, `longitude`), a `horizontalAccuracy` in meters and the `timestamp` the provider took it at. It throws `Location.Failure.denied` or `.unavailable`, whose `errorDescription` is a fixed English sentence, and `CancellationError` when its task is cancelled first. The structs' initializers are internal, so a program cannot make up a fix.

## How it works

```mermaid
flowchart LR
    program["program: import Capabilities"] --> swiftc["swiftc build"]
    swiftc --> stub["this module"]
    stub --> fixture["DUI_LOCATION_FIXTURE"]
    program --> engine["engine"]
    engine --> table["ResolveCapabilities table"]
    table --> provider["host LocationProvider"]
```

In a `swiftc` build the stub answers from the `DUI_LOCATION_FIXTURE` environment variable, the same fixture the conformance harness gives the engine as a `FixedLocationProvider`: unset or `denied` throws `.denied`, `unavailable` throws `.unavailable`, `pending` waits until its task is cancelled, and `latitude,longitude,accuracy,secondsSince1970` returns that fix. `Conformance/capability-fixtures.json` names the fixture of each conformance program; a program not listed is denied, as a program without a grant is in the engine.

SwiftPM builds this target so the stub always compiles in Swift 6 mode. The conformance harness builds it again with `swiftc` into a static library under `.build/conformance-cache` and links it only into programs that import it.

## Files

- `Location.swift`: the public surface, which must match the resolver's table.
- `LocationFixture.swift`: the `swiftc` build's answer from the fixture.
