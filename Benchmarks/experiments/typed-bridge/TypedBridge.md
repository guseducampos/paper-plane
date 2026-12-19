# Typed bridge experiment

A standalone SwiftUI program, outside the engine, that models the bridge's tree of `ViewNode`-like values and draws the same 1,000-row screen in several ways, to see how much of the engine's update time comes from the shape of the views the bridge hands SwiftUI. Round 46's typed bridge (`Sources/EngineSwiftUI/ViewSinks.swift`) rests on it.

```sh
swiftc -O -target arm64-apple-macosx26.0 main.swift -o bench
./bench 1000 700 plain                   # erased bridge vs fully typed tree vs sites vs native
./bench 1000 700 plain modifiers         # typed modifier chains, children in a ForEach of erased slots
./bench 1000 700 plain modifiers tuples  # typed modifier chains, children as a fixed tuple of erased slots
```

The arguments are the row count, a fixed window height (0 fits the content) and the options. `plain` draws each row's toggle as a `Text`. Each line is the median main-thread CPU time of one update, over 12 updates after 2 warm-ups, each followed by 120 ms of run loop.

Measured on an M1 Pro (change one text / toggle one row / add a row, ms):

| Shape | Text | Row | Add |
|---|---|---|---|
| The engine's bridge before round 46: every node an `AnyView`, each modifier wrapping its receiver in another, children in `ForEach(indices)` of `NodeView`s | 37 | 49 | 97 |
| Typed modifier chains, children in a `ForEach` of erased slots | 32 | 43 | 81 |
| Typed modifier chains, children as a fixed tuple of erased slots | 29–31 | 40 | 76 |
| Fully typed tree, one erasure per row or conditional | 26 | 37 | 70 |
| Compiled SwiftUI | 25 | 39 | 75 |

Notifying only the changed node through per-node observable sites gained nothing: SwiftUI's cost per update follows the number of views on screen, however few bodies run again.

In the real engine the round's typed shape (the third line) measured within noise of the erased shape on the six fixed UI benchmarks, whose controls carry the harness's frame reporters, and about 16% faster per press on a screen of 1,000 rows of plain text; `Benchmarks/Benchmarks.md` has the numbers.
