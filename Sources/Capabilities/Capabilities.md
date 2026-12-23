# Capabilities

The stub module that generated programs import to reach host capabilities. It is real Swift, so a program the engine accepts also compiles with `swiftc`, as `AGENTS.md` requires. The engine never interprets this module: `EngineResolve` declares the same surface in `ResolveCapabilities.swift`, and `capabilityInterfaceMatchesTheStub` in `Tests/EngineTests/CapabilityTests.swift` fails when the two disagree. See the [architecture overview](../../Docs/Architecture.md).

One module holds every capability, so a program writes one import, `import Capabilities`, whatever it uses.

## What it builds

- `Host`: `@MainActor` async throwing actions. `Host.call(_:payload:) -> Data` runs a host action and returns its reply. `Host.emit(_:payload:)` reports an event, `Host.sendPrompt(_:)` proposes a message and `Host.copy(_:)` copies text. They throw `HostFailure.denied` or `.unavailable`, and `CancellationError` when cancelled.
- `HostFailure`: another name for `Host.Failure`. Foundation has its own `Host` class on macOS, so Swift rejects the type `Host.Failure`, and the pattern `catch Host.Failure.denied`, in a file that imports SwiftUI. The resolver rejects both there and names this alias.
- `HostData`: `@MainActor` async throwing reads. `HostData.read(_:) -> Data` and `HostData.text(_:) -> String` return the current value of a key. `HostData.next(_:) -> Data` waits until the value differs from the last one this program received. They throw `HostData.Failure.denied` or `.unavailable`, and `CancellationError` when cancelled.
- `Location`: `Location.current()`, an async throwing call on the main actor that returns a `Location.Fix` with a `Location.Coordinate` (`latitude`, `longitude`), a `horizontalAccuracy` in meters and the `timestamp` the provider took it at. It throws `Location.Failure.denied` or `.unavailable`, whose `errorDescription` is a fixed English sentence, and `CancellationError` when its task is cancelled first. The structs' initializers are internal, so a program cannot make up a fix.
- `MetalShaderView`: `MetalShaderView(fragment:time:touch:parameters:)`, a pure-rendering SwiftUI view stub (draws a black placeholder under `swiftc` while the engine compiles and renders the sandboxed MSL fragment on the GPU) checked against the resolver's capability interface table. It accesses no host data or user permissions, so it is governed by static/runtime MSL validation and VM node/argument limits rather than `CapabilityAccess`.

## How it works

```mermaid
flowchart LR
    program["program: import Capabilities"] --> swiftc["swiftc build"]
    swiftc --> stub["this module"]
    stub --> fixture["PAPER_PLANE_LOCATION_FIXTURE"]
    program --> engine["engine"]
    engine --> table["ResolveCapabilities table"]
    table --> provider["host LocationProvider"]
```

In a `swiftc` build the stub answers from the `PAPER_PLANE_LOCATION_FIXTURE` environment variable, the same fixture the conformance harness gives the engine as a `FixedLocationProvider`: unset or `denied` throws `.denied`, `unavailable` throws `.unavailable`, `pending` waits until its task is cancelled, and `latitude,longitude,accuracy,secondsSince1970` returns that fix. A fix fixture has exactly four numbers, a latitude within ±90, a longitude within ±180, a finite accuracy of at least 0 and a time within 1e11 seconds of 1970; anything else is malformed. `LocationFixture.parse` and `FixedLocationProvider(fixture:)` follow the same rules, and `theStubAndTheEngineReadEveryFixtureTheSameWay` feeds both a table of good and malformed fixtures and requires the same answer. The stub turns a malformed fixture into `.unavailable`, and the harness fails any program whose listed fixture is malformed before running it.

`Location.current()` yields once with `Task.yield()` before it answers, for every fixture, because a real provider always suspends and the engine always suspends the calling task. Without it a `swiftc` build ran a denied call straight through, so a second task printed after the first where the engine printed it before, and two state writes around the call landed in one update instead of two (`location-call-suspends-before-answering.swift`, `two-location-calls-in-flight.swift`, `Interactive/location-call-between-two-state-writes.swift`). The network has no such stub: conformance programs never send a real request, and refused ones are compared only in engine tests. As everywhere in the corpus, capability programs print only what does not depend on timing; these three programs stay as guards of the one suspension each side makes. `Conformance/capability-fixtures.json` names the fixture of each conformance program; a program not listed is denied, as a program without a grant is in the engine.

SwiftPM builds this target so the stub always compiles in Swift 6 mode. The conformance harness builds it again with `swiftc` into a static library under `.build/conformance-cache` and links it only into programs that import it.

In `swiftc` builds, two variables answer the host calls. Each call yields once before it answers, like `Location.current()`.

| Variable | Values |
|---|---|
| `PAPER_PLANE_HOST_DATA_FIXTURE` | `denied`, `unavailable`, `pending`, or a JSON object. Each key maps to a string, or to an array of strings that `HostData.next` steps through. An empty array, or two equal neighbors, is malformed. |
| `PAPER_PLANE_HOST_FIXTURE` | `allow`, `denied`, `unavailable`, `pending`, or a JSON object of replies for `Host.call`. An action it does not list is unavailable. |

`Conformance/host-fixtures.json` holds both for each program.

## Files

- `Host.swift`: the public `Host` capability surface.
- `HostFixture.swift`: the `swiftc` build's `PAPER_PLANE_HOST_FIXTURE` stub answer.
- `HostData.swift`: the public `HostData` capability surface.
- `HostDataFixture.swift`: the `swiftc` build's `PAPER_PLANE_HOST_DATA_FIXTURE` stub answer.
- `Location.swift`: the public surface, which must match the resolver's table.
- `LocationFixture.swift`: the `swiftc` build's answer from the fixture.
- `MetalShaderView.swift`: the `swiftc` build's SwiftUI stub for on-the-fly sandboxed Metal fragment shaders.
