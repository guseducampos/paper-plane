# Benchmarks

Fixed programs for measuring the engine, so numbers can be compared between rounds. Numbers only mean something from a release build:

```sh
swift build -c release
.build/release/dui bench Benchmarks/compile-500-lines.swift
.build/release/dui bench Benchmarks/vm-loop-and-recursion.swift
.build/release/dui bench Benchmarks/view-tree.swift
```

For a program with `ContentView`, `bench` also reports the view median, which runs the program and builds its root view, and the rebuild median, which presses the first button of one live session and rebuilds the view.

Run each command five times and take the middle result, because one run is not reliable. Single compile runs moved about 15%, from 3.28 to 3.80 ms, and the middle of five runs about 9%, from 3.33 to 3.63 ms. VM time moved about 4%. Thresholds apply to the middle of five runs.

| Program | Measures | Baseline on an M1 Pro | Slower when above | Target |
|---|---|---|---|---|
| `compile-500-lines.swift` | Parse, resolve and compile | 3.63 ms compile | 15% | 10 ms |
| `vm-loop-and-recursion.swift` | VM speed: 100 million loop iterations plus `fib(35)` | 1,956 ms run | 5% | None yet |
| `view-tree.swift` | Building a deep, wide view tree with 2,047 buttons, and rebuilding it after a press | 3.04 ms view, 2.89 ms rebuild | 15% | 16 ms |

Every baseline is the middle of five runs. A result past its threshold is a suspected slowdown. Under heavy machine load, confirm it by building the old commit and alternating runs of both binaries, because load can move a number further than the threshold. When a round makes a real change to a number, update the baseline in the same commit and say why it moved.

`dui bench` does not report a program that traps, so a sudden speedup needs a check with `dui run` before you trust it. It also counts one line too many for a file ending in a newline.

When this machine is busy, compare on another quiet Mac by building both commits there and alternating them. On an M4 Pro, giving actions stable ids moved `view-tree.swift` from 1.56 to 1.93 ms to build and from 1.48 to 1.80 ms to rebuild, while the VM and compile benchmarks stayed within 2%.
