# EngineTests

Tests for properties that comparing with `swiftc` cannot show: memory safety, resuming, and surviving hostile input. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

A Swift Testing target, run with `swift test --filter EngineTests`.

## How it works

```mermaid
flowchart TD
    corpus["Conformance/Accepted programs"] --> leaks["No heap objects left after running"]
    corpus --> resume["Same output when paused every 3 steps"]
    hostile["Generated hostile source"] --> reject["Rejected, never a crash or hang"]
    limits["Runaway programs"] --> trap["Stopped by a limit with the right reason"]
    errors["Broken programs"] --> reported["All diagnostics reported with lines"]
```

| Group | Examples |
|---|---|
| Heap | Every accepted program ends with zero live objects, except `self-referencing-closure.swift`, which forms a real cycle |
| Resume | Pausing every 3 steps across accepted and trapping programs changes neither output nor outcome. Quantums 0 to 2 get through calls |
| Limits | Infinite loops, unbounded recursion, allocation, string growth and printed output |
| Caller stack | Compiling deep source from a 64 KB thread, which overflows without the compile thread |
| Hostile input | Operator chains, postfix chains, deep nesting, long `else if` chains, bracket nests, types and defaults that expand exponentially |

A new crash or hang found in the engine gets a test here. A wrong result gets a conformance program instead.

## Files

- `EngineTests.swift`: all of the above.
