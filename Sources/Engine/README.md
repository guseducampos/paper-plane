# Engine

The public API. A host app imports only this target, which connects the stages. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `compileProgram(source:)`: source to a `CompiledProgram`, or diagnostics.
- `execute(_:limits:stepQuantum:)`: runs a `CompiledProgram`.
- `runProgram(source:limits:stepQuantum:)`: both of the above.
- `measureLeaks(source:)`: runs a program and reports what is still allocated.
- `evaluateRootView(_:limits:stepQuantum:)`: returns a `ViewResult` with a `ViewOutcome`. It runs a `CompiledProgram`, then builds `ContentView().body` into a `ViewNode`, and reports what is still allocated.
- `RunResult`, `RunOutcome`, `RuntimeTrap`: what a run returns.
- `ProgramSession`: keeps one program alive for a view. It builds the root view, runs button actions and binding writes, and rebuilds the view after each one. Each action gets its own step budget, `defaultEventSteps`.

It also re-exports `Diagnostic`, `DiagnosticCode`, `SourceMap`, `ResourceLimits` and `ViewNode`.

## How it works

```mermaid
sequenceDiagram
    participant Host
    participant Engine
    participant Compiler as Compile thread
    participant Machine
    Host->>Engine: runProgram(source)
    Engine->>Compiler: parse, resolve, compile
    Compiler-->>Engine: Program or diagnostics
    alt rejected
        Engine-->>Host: rejected(diagnostics)
    else compiled
        loop until finished
            Engine->>Machine: run(stepQuantum)
            Machine-->>Engine: paused, completed or trapped
        end
        Engine-->>Host: output and outcome
    end
```

Compilation runs on its own thread with a 256 MB stack, and the caller waits for it. SwiftSyntax and the resolver are recursive, and every thread except the main thread gets a 512 KiB stack by default, so this keeps deep but valid input from overflowing. The depth limits in earlier stages still apply.

`CompiledProgram` can be run many times. A `Machine` is created per run, so runs do not share state.

Trap positions come back from the VM as UTF-8 offsets, and this target turns them into line numbers using the `SourceMap` kept in `CompiledProgram`.

## Files

- `Engine.swift`: all of the above.
