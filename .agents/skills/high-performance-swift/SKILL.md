---
name: high-performance-swift
description: Measure and optimize Paper Plane's compiler, VM, heap and SwiftUI bridge. Use for performance investigations, hot path changes and speed or memory tradeoffs in build settings.
---

# Swift performance in Paper Plane

Start with the [performance targets](../../../AGENTS.md#performance) and the [benchmark definitions](../../../Benchmarks/Benchmarks.md#what-each-metric-measures). Identify the slow operation and a representative program before editing. A faster VM can have little effect on a frame dominated by SwiftUI layout.

## Choose a measurement

| Question | Workload | Evidence to consult |
|---|---|---|
| Which compiler stage is slow? | `compile-500-lines` with parse, resolve and emit timings | [Compiler and toolchain](references/toolchain.md) |
| Did dispatch, object access or state writes change? | `vm-loop-and-recursion`, `vm-object-properties`, `vm-state-writes`, `vm-animation-scopes` | [VM and heap](references/vm.md) |
| Is the cost in tree construction or SwiftUI? | Compare `view-tree` with `ui-text-rows`, `ui-dashboard` and `ui-rows` | [SwiftUI bridge](references/bridge.md) |

Use `Scripts/perf-baseline.sh` for comparisons across implementations and `Scripts/perf-baseline.sh profile` for Time Profiler samples. For memory changes, measure allocations or peak memory under the same workload and check retained state after repeated updates.

## Compare equivalent builds

Build the base revision and candidate separately with the same compiler, SDK and SwiftSyntax mode. Follow the [toolchain setup](../../../AGENTS.md#toolchain). For example, with prebuilt frameworks installed, run the following from the repository root.

```sh
PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift build -c release
.build/release/paperplane bench Benchmarks/compile-500-lines.swift
```

Rebuild after release tests because test instrumentation changes timings. Alternate five runs per revision at a load average below four. Keep other builds and tests idle. Compare medians. When a small change moves VM timings, compare retired instructions, cycles and linked addresses before attributing the difference to source changes.

## Protect correctness

- After VM changes run `Scripts/check-vm-access-checks.sh`. For `Machine.swift`, use a clean release build, run all four VM workloads and [compare the disassembly](references/vm.md#inspect-the-dispatch-loop).
- Preserve input checks, ownership, exclusivity, suspension points and main-thread budgets. Avoid unchecked optimization and assumptions that the entire host is single-threaded.
- For bridge changes, verify structural identity, stack limits and interactive behavior against compiled SwiftUI. Keep generated changes in the generator.

## Report evidence

Include the comparison base, toolchain, load average, workload, metric, medians and any regressions. Distinguish current measurements from hypotheses. The references preserve historical experiments on an M1 Pro with Swift 6.4.2, including unsuccessful approaches. Recheck toolchain-sensitive findings before applying them elsewhere.
