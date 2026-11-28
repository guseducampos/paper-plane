---
name: high-performance-swift
description: How to write and verify fast, low-memory Swift in this engine's hot paths. Use before changing the VM dispatch loop, the heap, the bridge or its generator, resolver hot paths or build settings for speed or memory, and before adopting any Swift performance feature.
---

# High-performance Swift in this engine

Rules live in `AGENTS.md` (Performance, Gotchas). This skill holds what was measured or confirmed, and how to check a change. Each statement carries its status:

- **measured**: a benchmark in this repo showed it, on an M1 Pro with Swift 6.4.2. The number is given.
- **confirmed**: checked in the installed toolchain, SDK or build products.
- **source**: Swift Evolution or swift.org says so.
- **hypothesis**: not measured yet. Measure before relying on it, then update this file.

## 1. Find out where the time is before changing anything

- Run `Scripts/perf-baseline.sh` for the four-sided comparison (engine, `swiftc -O`, web vanilla, web React) and `Scripts/perf-baseline.sh profile` for Time Profiler buckets. `Benchmarks/README.md` has the tables.
- measured: on a UI update the engine itself (VM, tree building, sharing, publishing) is about 5% of main-thread time. About 73% is SwiftUI's update and layout, the same as in a compiled build. Making the interpreter faster does not move press-to-frame numbers; changing what the bridge hands to SwiftUI does.
- measured: SwiftUI's cost per update grows with the number of views on screen, however few changed. With 1,000 text rows in a `VStack`, changing one text costs about 25 ms in a compiled SwiftUI program. Notifying only the changed node (one observable object per node) saved nothing (`Benchmarks/experiments/typed-bridge`).
- When a question is about SwiftUI and not about the engine, answer it with a standalone program first, as `Benchmarks/experiments/typed-bridge/main.swift` does: build the same screen several ways, compile with `swiftc -O`, and compare main-thread CPU time per update. It takes minutes, and it told us which bridge design to build before any engine code changed.

## 2. Measuring

- Release builds only. Middle of five runs, alternated with a build of the base commit (`git archive <base>` into a scratch folder with `Vendor` symlinked), at a load average below 4. Never build or test while measuring.
- VM: `dui bench` on `vm-loop-and-recursion`, `vm-object-properties`, `vm-state-writes`, `vm-animation-scopes`. Compile stages: `compile-500-lines`. Bridge: `view-tree`, `ui-text-rows`, `ui-dashboard`, `ui-rows`.
- After any change to `Sources/EngineVM/Machine.swift`, disassemble the loop and compare with the base:
  `xcrun llvm-objdump -d -r --no-show-raw-insn --disassemble-symbols='_$s8EngineVM7MachineC3run11stepQuantumAA0C6StatusOSi_tF' .build/release/EngineVM.o`
  Count the `swift_beginAccess`, `swift_endAccess`, `swift_retain`, `swift_release` and `swift_bridgeObject*` call sites, and check whether the top of the loop loads `pc`, `raw` and `refs` from the stack.

## 3. The VM dispatch loop

- measured: runtime exclusivity checks cost the VM 8% on `vm-loop-and-recursion` (1,916 to 1,767 ms), 23% on `vm-object-properties` (305 to 235 ms) and 37% on `vm-state-writes` (165 to 104 ms). That is the difference between the normal release build and one with `-enforce-exclusivity=unchecked` on `EngineVM` alone.
- confirmed: `Machine.run` held 48 `swift_beginAccess` call sites, and reloaded `pc` from the stack at the top of every instruction, because its mutable locals were bound to memory.
- source: Swift checks exclusivity at run time for class properties, globals, and locals captured by escaping closures ("Swift 5 Exclusivity Enforcement", swift.org). So in a hot function:
  - do not let a nested function, a closure or an `@autoclosure` argument capture the function's mutable locals;
  - do not read or write the machine's `var` properties per instruction; copy what the loop needs into locals or reach it through raw pointers, and write back when leaving the loop.
- hypothesis: removing those captures and property accesses gives the same gain as the flag while keeping the checks everywhere else. Prefer that fix. The flag turns a real access conflict into silent memory corruption, and `unsafeFlags` makes a package product ineligible as a dependency of another package (confirmed in the PackageDescription documentation).
- Keep rare work in `@inline(never)` functions outside the switch (measured earlier: a larger `makeView` in the loop cost 10%; see `Sources/EngineVM/README.md`).
- source: `@inline(always)` (SE-0496, Swift 6.3) makes a call that cannot be inlined a compile error, where `@inline(__always)` fails silently. Use it on helpers that must inline. It cannot be combined with `@usableFromInline`, and it does not make an internal function inlinable across modules.
- Do not add Swift classes, existentials or `Any` to the loop. Values use the hand-written non-atomic counts in `Heap`.
- confirmed: `-assume-single-threaded` is a hidden flag with no documented contract, and values do cross threads here (network, host closures). `-Ounchecked` removes the traps that keep bad input from crashing the host. Use neither.
- confirmed: `Span` and `MutableSpan` add bounds checks the VM's raw pointers do not have, and a span over hand-allocated memory needs lifetime annotations that are still experimental in 6.4. They are for library-style code, not for the loop.

## 4. The bridge

- measured: type erasure is what makes the bridge slower than compiled SwiftUI. In the experiment, every node as its own `AnyView` with children in a `ForEach` over indexes cost 37 ms per update at 1,000 rows; typed modifier chains with fixed tuples of slots 29 to 31 ms; a fully typed tree 26 ms; compiled SwiftUI 25 ms.
- measured: in the engine the typed shape gained less than in the experiment: `ui-text-rows` press to frame 57.5 to 49.1 ms, `ui-dashboard` 22.6 to 20.1 ms, screens made mostly of controls unchanged. What remains is one erased `NodeView` per child.
- measured: each distinct typed modifier chain costs about 3.4 KB of runtime metadata that the Swift runtime never frees, and about 20 µs on its first draw. Anything that creates types at run time needs a process-wide budget (`TypedChainBudget`) whose signature covers everything that changes the type, and a fallback past it.
- Build SwiftUI values through generic functions marked never to be specialized, one small `@inline(never)` function per API: the frame of `build` times the modifier limit must fit the stack (AGENTS.md, Gotchas).
- Do not wrap bridged children in `EquatableView` or `.equatable()` (AGENTS.md, Gotchas).
- confirmed: the bridge calls about 20 small `ViewNode` accessors in `EngineVM` as real calls, because release builds pass no cross-module optimization flag. hypothesis: `@inlinable` on those accessors, or `-package-cmo`, helps bridge reads a little; judge by `view-tree` and by the build time of `EngineSwiftUI`.

## 5. Resolver and compile stages

- hypothesis: the resolver throws untyped errors at about 700 sites and probes overloads with `try?`. Typed throws (SE-0413) avoid boxing each thrown error. Look for `swift_allocError` in a CPU profile of `compile-500-lines` first; if it is rare, do not convert.
- Never write a large array or dictionary literal in generated Swift (AGENTS.md, Gotchas: 187 seconds and 58 GB).

## 6. What Swift 6.2 to 6.4 does not give this engine

Checked, so nobody checks again:

- confirmed: `UniqueArray`, `UniqueBox`, `Ref`, `MutableRef`, `Iterable` and `String.isTriviallyIdentical` need macOS and iOS 27. The minimum here is 26.
- `InlineArray` (usable on 26) fits fixed-size tables only. `ViewNode.arguments` varies in length.
- Noncopyable types and `consuming`/`borrowing`: the VM's frames, heap and handles are already raw pointers with manual counts, so there is no ARC traffic left in `run` (confirmed: no `swift_retain` call sites there).
- `@specialized` (SE-0460) pre-specializes listed types only. It cannot help types assembled at run time.
- Concurrency additions (`nonisolated(nonsending)`, default main-actor isolation, `Observations`) change annotations, not cost, for code that always runs on the main actor. `Task.immediate` is already used.
- `@_noLocks`, `@_noAllocation` and the performance-annotation flags are underscored or hidden. Do not rely on them.
- The 6.2 to 6.4 release notes name no compiler or runtime speed-up that arrives without a source change.

## 7. Reporting

- Every performance claim in a commit or report includes its benchmark result, the base it was compared with, and the load average (AGENTS.md).
- A measured negative result is worth recording. Put it in `Benchmarks/README.md` and, if it is a rule, here.
- When a hypothesis above is measured, change its status and add the number.
