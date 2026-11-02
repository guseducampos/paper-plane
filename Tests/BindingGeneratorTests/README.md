# BindingGeneratorTests

Tests for the binding generator. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

A Swift Testing target, run with `swift test --filter BindingGeneratorTests`.

## How it works

```mermaid
flowchart LR
    sdk["Current SDK"] --> regenerate["Regenerate in memory"]
    regenerate --> compare["Equal to committed files?"]
    samples["Small sample interfaces"] --> rules["Reading rules"]
```

- **Drift:** regenerating from the current SDK must match the committed files exactly.
- **Reading rules:** module selectors, `#if` clauses, availability, unsupported overloads and defaults, each on a small sample.

Whether generated code behaves like Swift is checked by the `Rendered` conformance programs.

## Files

- `BindingGeneratorTests.swift`: all of the above.
