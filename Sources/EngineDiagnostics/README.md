# EngineDiagnostics

The shared language for reporting problems. Every stage reports through it, and it depends on nothing. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `Diagnostic`: one problem, with a code, line, column, the unsupported item and an optional alternative.
- `DiagnosticCode`: the closed list of reasons a program can be refused.
- `SourcePosition`: a line and column.
- `SourceMap`: converts UTF-8 offsets to line and column.

## How it works

```mermaid
flowchart LR
    stages["Parse, Resolve, Compile"] -->|"code, UTF-8 offset, item"| map["SourceMap"]
    map -->|"line and column"| diagnostic["Diagnostic"]
    trap["VM trap with offset"] --> map
    map -->|"line"| runtime["RuntimeTrap in Engine"]
    diagnostic --> reader["Agent or test"]
```

Earlier stages store positions as plain `Int32` UTF-8 offsets. `SourceMap` scans the source for line starts once, then finds a line by binary search. Line numbers are only computed when something goes wrong, so compiling a healthy program does not pay for them.

Diagnostics are read by agents, so tests assert on `code` and `line`, never on message text. `unhandledError` marks a throwing call without `try` and an error no handler takes, and `asyncContext` an `await` or async call where Swift allows none. `internalError` marks a program the engine's own stages disagree on, such as a closure capture the compiler finds no value for, which only a resolver bug produces; the program is not at fault, so the agent should report it rather than change the code.

## Files

- `Diagnostic.swift`: `DiagnosticCode`, `SourcePosition`, `Diagnostic`.
- `SourceMap.swift`: offset-to-line lookup.
