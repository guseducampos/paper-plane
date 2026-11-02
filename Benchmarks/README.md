# Benchmarks

Fixed programs for measuring the engine, so numbers can be compared between rounds. Numbers only mean something from a release build:

```sh
swift build -c release
.build/release/dui bench Benchmarks/compile-500-lines.swift
.build/release/dui bench Benchmarks/vm-loop-and-recursion.swift
```

Run each command five times and take the middle result, because one run is not reliable. Compile time moved about 10% between runs, from 3.43 to 3.80 ms, and VM time about 1%.

| Program | Measures | Baseline on an M1 Pro | Slower when above | Target |
|---|---|---|---|---|
| `compile-500-lines.swift` | Parse, resolve and compile | 3.63 ms compile | 15% | 10 ms |
| `vm-loop-and-recursion.swift` | VM speed: 100 million loop iterations plus `fib(35)` | 1,908 ms run | 5% | None yet |

Both baselines are the middle of five runs. A result past its threshold is a confirmed slowdown. When a round makes a real change to a number, update the baseline in the same commit and say why it moved.

`dui bench` does not report a program that traps, so a sudden speedup needs a check with `dui run` before you trust it. It also counts one line too many for a file ending in a newline.
