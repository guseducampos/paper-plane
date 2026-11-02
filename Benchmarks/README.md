# Benchmarks

Fixed programs for measuring the engine, so numbers can be compared between rounds. Numbers only mean something from a release build:

```sh
swift build -c release
.build/release/dui bench Benchmarks/compile-500-lines.swift
.build/release/dui bench Benchmarks/vm-loop-and-recursion.swift
```

| Program | Measures | Baseline on an M1 Pro | Target |
|---|---|---|---|
| `compile-500-lines.swift` | Parse, resolve and compile | 3.43 ms compile | 10 ms |
| `vm-loop-and-recursion.swift` | VM speed: 100 million loop iterations plus `fib(35)` | 1,929 ms run | None yet |

When a round makes a real change to a number, update the baseline in the same commit and say why it moved.
