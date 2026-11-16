# EngineTests

Tests for properties that comparing with `swiftc` cannot show: memory safety, resuming, and surviving hostile input. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

A Swift Testing target, run with `swift test --filter EngineTests`.

## How it works

```mermaid
flowchart TD
    corpus["Conformance/Accepted programs"] --> leaks["No heap objects left after running"]
    corpus --> resume["Same output and outcome when paused at quantums 1 and 3"]
    trapping["Conformance/Trapping programs"] --> resume
    hostile["Generated hostile source"] --> reject["Rejected, never a crash or hang"]
    limits["Runaway programs"] --> trap["Stopped by a limit with the right reason"]
    errors["Broken programs"] --> reported["All diagnostics reported with lines"]
```

| Group | Examples |
|---|---|
| Heap | Every accepted program ends with zero live objects, except `self-referencing-closure.swift`, which forms a real cycle |
| Resume | Pausing at quantums 1 and 3 across accepted and trapping programs changes neither output nor outcome. Quantums from -1 to 2 run each call once, and the step limit stops a program at any quantum |
| Views | Building a root view leaves nothing allocated, and traps and step limits while building it are reported |
| Actions | A runaway action stops at its limit, each action gets a full budget, a trap stops the program, unknown actions are ignored, and replaced closures are released. Ids follow the place in the tree: a stale action from a removed button runs nothing, a button after an `if` keeps its id, and the branches of an `if` never share one |
| Limits | Infinite loops, unbounded recursion, allocation, string growth, a growing array of `UUID`s, equality nested past the call depth, and printed output |
| Values | Random `UUID`s carry the version 4 and RFC 4122 variant bits |
| Library | Hostile `String(format:)` formats and mismatched arguments are rejected, huge library results stop at the memory limit, long searches are charged steps, and the library's preconditions trap instead of crashing the host. Sets and dictionaries of a million keys stop at the step limit, ones that grow without end stop at the memory limit, and a dictionary literal with a repeated key traps. The clock reads the host's time, and extreme dates, components and amounts trap with `invalidDate` instead of reaching Foundation |
| Caller stack | Compiling deep source from a 64 KB thread, which overflows without the compile thread |
| Navigation | Stacks nested through child views stop at the container limit, only active links build their destinations, a view that links to itself builds only the pushed levels, a popped screen loses its state while the root keeps its own, tab views and stacks nested through child views share the limit, and values of every supported type push their own destination |
| Selection | Pickers nested through child views stop at the container limit. A sheet builds its content only while presented and starts fresh each time, `dismiss()` pops a pushed screen in a sheet before it closes the sheet, a sheet presented from a sheet closes on its own, an item sheet follows its item, an alert's action runs before it closes, only the first of two sheets presented at once is built, an open sheet keeps its level when an earlier presentation asks for it and the waiting one shows once it closes, an alert with an error names it in its diagnostic, and sheets presented from sheets stop at the limit. A tab's tag and a list row write their values and a list clears, a sidebar row selects what the detail shows, and split views nested through child views stop at the limit. The back button and `dismiss()` remove the last value of a program-owned path, and controls in a sheet write the presenting view's state |
| Rules | No file in an engine target imports AppKit or Cocoa or names an `NS` type outside Foundation's, so an iOS host stays possible |
| Hostile input | Operator chains, postfix chains, deep nesting, long `else if` chains, bracket nests, types and defaults that expand exponentially |

A new crash or hang found in the engine gets a test here. A wrong result gets a conformance program instead.

## Files

- `EngineTests.swift`: all of the above except the library group.
- `LibraryTests.swift`: the library group.
- `NavigationTests.swift`: the navigation group.
- `SelectionTests.swift`: the selection and presentation group.
