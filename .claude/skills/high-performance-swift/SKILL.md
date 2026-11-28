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

- measured: `swift test -c release` rebuilds `.build/release` with `-enable-testing`, and a `dui` from that build ran `vm-state-writes` in 118 ms against 98 ms, and the base's `vm-loop-and-recursion` in 1,980 ms against 1,918 ms. Rebuild with `swift build -c release` before copying or measuring a binary.
- Release builds only. Middle of five runs, alternated with a build of the base commit (`git archive <base>` into a scratch folder with `Vendor` symlinked), at a load average below 4. Never build or test while measuring.
- VM: `dui bench` on `vm-loop-and-recursion`, `vm-object-properties`, `vm-state-writes`, `vm-animation-scopes`. Compile stages: `compile-500-lines`. Bridge: `view-tree`, `ui-text-rows`, `ui-dashboard`, `ui-rows`.
- After any change to `Sources/EngineVM/Machine.swift`, disassemble the loop and compare with the base:
  `xcrun llvm-objdump -d -r --no-show-raw-insn --disassemble-symbols='_$s8EngineVM7MachineC3run11stepQuantumAA0C6StatusOSi_tF' .build/release/EngineVM.o`
  Count the `swift_beginAccess`, `swift_endAccess`, `swift_retain`, `swift_release` and `swift_bridgeObject*` call sites, and check whether the top of the loop loads `pc`, `raw` and `refs` from the stack.
  `Scripts/check-vm-access-checks.sh` builds release and fails when `Machine.run` or the other functions it lists gain a `swift_beginAccess` call site.

## 3. The VM dispatch loop

- measured: runtime exclusivity checks cost the round 46 VM 8% on `vm-loop-and-recursion` (1,916 to 1,767 ms), 23% on `vm-object-properties` (305 to 235 ms) and 37% on `vm-state-writes` (165 to 104 ms), the difference between the normal release build and one with `-enforce-exclusivity=unchecked` on `EngineVM` alone.
- measured (round 47): removing their causes in the source, with the flag off, together with the branch fix below, gave `vm-loop-and-recursion` 1,914 to 1,635 ms (unchecked base 1,756), `vm-object-properties` 301.1 to 234.5 ms (234.3), `vm-state-writes` 163.1 to 101.1 ms (103.4) and `vm-animation-scopes` 2.74 to 2.45 ms (2.33; three other sets put the head 2% to 11% below the unchecked base, so that benchmark sits within its noise of it). `Machine.run` went from 48 `swift_beginAccess` call sites to none; `Scripts/check-vm-access-checks.sh` guards it.
- confirmed: where the checks came from, and how to spot each in the disassembly:
  - a nested function (`enterCall`, marked `@inline(__always)` and only called directly) that captured `run`'s mutable locals: six locals moved into boxes on the stack, each with a long `swift_beginAccess` at function entry (the address operand is `sp + offset`, not `self + offset`). Removing it took those six checks away but changed no timing, because an `@autoclosure` argument (`performBinding`'s position) still captured `pc`, `function` and `codeBase`, and `pc` was still reloaded from the stack before every instruction. Removing both put `pc` in a register and gave the first 2.3%.
  - every `heap.release` on the machine's `var heap: Heap`: one untracked check per call (flags `0x21`, address `self + offset`), because `Heap`'s mutating methods call code the optimizer cannot see through (`Array.append`, `String`, `Set`). Reads of `writeTracking.isArmed` and `network.sliceCharge` were checked for the same reason: the struct around the field is touched elsewhere by such calls.
  - a plain `Int` or `Bool` stored property that is only read and assigned, never passed `inout` or mutated around an opaque call, is proven conflict-free in a whole-module build and costs nothing. Moving `isArmed` and `sliceCharge` out of their structs into such properties removed their checks.
- What to do in a hot function: no nested function, closure or `@autoclosure` that captures a mutable local; keep scalars the loop reads as plain stored properties; reach a struct whose methods call opaque code through a pointer allocated once (in release only: `#if DEBUG` keeps a stored property so `swift test` still checks it), and write down why nothing can re-enter it while a pointer access is open.
- measured: a conditional jump compiled as a select is as costly as the checks were. Once `pc` was in a register, LLVM turned `if raw[a] == 0 { pc += offset }` into a `csel` on the loaded value, so the next instruction's address waited on a load and a compare: at the same instruction count, a counting loop took 4.27 G cycles instead of 3.63 G and `vm-object-properties` 10.44 G instead of 7.57 G (3.0 instead of 3.9 instructions per cycle). `_slowPath(condition)` keeps the branch. Look for a `csel` or `csinc` whose result reaches the `pc` register in the disassembly. With that fixed, the unchecked base is no longer an upper bound: the head runs as fast as it or faster on the loop, object and state benchmarks, and the flag on the head's source changes nothing (cycles within 0.6%).
- Compare `instructions retired` and `cycles elapsed` from `/usr/bin/time -l dui run <program>`: they move less than 1% between runs, where `dui bench` moves 4%. Instructions down with cycles flat means a stall, not a check.
- measured, negative: with the select in place, decoding the instruction from one 64-bit load, or decoding `a`, `b` and `c` at each use, made `vm-object-properties` 5% and 6% slower; aligning every branch target to 32 bytes (`-Xllvm -align-all-nofallthru-blocks=5`) and storing `pc` to memory every instruction changed nothing. None of them touched the cause.
- measured: three harmless edits (removing `pauseOrTrap`'s unused parameter, clamping the quantum in `run`, adding an unused parameter) moved the loop benchmarks by at most 2.3% in cycles at the head, and 1.6% at the base. The 20% recorded before round 47 was not reproduced with Swift 6.4.2.
- measured (round 47): the same treatment for building a view tree. Its tables (view paths and state, identities, pending actions and bindings) are dictionaries, sets and arrays of the machine, so each insert or lookup began a check; and `viewTreeProblem`, read once per node, was `public private(set)`, which the optimizer never proves conflict-free because other modules can reach it. With the tables in `UncheckedStorage` in release and the problem in private storage behind a public getter, `view-tree`'s view median went from 2.65 to 2.45 ms, matching the source built with the flag (2.46 ms); `ui-text-rows` 3.79 to 3.58 ms and `ui-dashboard` 0.737 to 0.705 ms.
- measured: holding a pointer in a final class costs a second dependent load on every access. Reaching the heap through `UncheckedStorage` instead of a pointer stored in the machine took `vm-object-properties` from 7.59 G to 7.75 G cycles, so the loop's heap and write log keep plain pointers.
- confirmed: Swift 6.4.2 crashed (`Found ownership error`, in `CopyPropagation`) on a closure passed to `filter` that read a property with unsafe addressors while the same function iterated another one; copying the set into a local first avoided it. The crash appeared first with a `~Copyable` storage struct and stayed with a final class, so it was not the struct; `UncheckedStorage` stayed a final class and the `~Copyable` form was not tried again.
- Keep rare work in `@inline(never)` functions outside the switch (measured earlier: a larger `makeView` in the loop cost 10%). Moving print and the string, range and closure instructions out in round 47 cut `vm-loop-and-recursion` by another 2.5% and `vm-state-writes` by 8% in runs alternated with the build before it, and cost `vm-object-properties` 2%.
- confirmed: `@inline(always)` (SE-0496) compiles without a flag in Swift 6.4.2; `pushFrame` uses it, so a failure to inline is a compile error instead of a silent slowdown. It cannot be combined with `@usableFromInline`, and it does not make an internal function inlinable across modules.
- source: Swift checks exclusivity at run time for class properties, globals, and locals captured by escaping closures ("Swift 5 Exclusivity Enforcement", swift.org). The flag turns a real access conflict into silent memory corruption, and `unsafeFlags` makes a package product ineligible as a dependency of another package (confirmed in the PackageDescription documentation). Do not ship it.
- Do not add Swift classes, existentials or `Any` to the loop. Values use the hand-written non-atomic counts in `Heap`.
- confirmed: `-assume-single-threaded` is a hidden flag with no documented contract, and values do cross threads here (network, host closures). `-Ounchecked` removes the traps that keep bad input from crashing the host. Use neither.
- confirmed: `Span` and `MutableSpan` add bounds checks the VM's raw pointers do not have, and a span over hand-allocated memory needs lifetime annotations that are still experimental in 6.4. They are for library-style code, not for the loop.
- measured (after round 47): `vm-loop-and-recursion` executes 954 million interpreted instructions in 22.0 G machine instructions and 5.31 G cycles, 23 instructions and 5.6 cycles each. Of the samples in `Machine.run`, 56% fall in the shared dispatch (opcode load, jump table load, indirect branch), 4% in decoding `a`, `b` and `c`, 5% in the step budget's load, subtract and store, and 35% in the handlers. `loadInt` is 24% of the instructions executed, `addIntImmediate` 14%, `addInt` 12%. The dispatch stall is the dependent chain `pc`, opcode, table, target; mispredictions were near zero in the CPU Counters table.
- Tests that sleep a few milliseconds hoping a batch is still running break when the VM gets faster; wait for `ProgramSession.isHandlingABatch` with a zero slice instead, and scale a workload that must take a minimum time from a measured probe run.
- To find which instruction a cost belongs to, record `xctrace record --template 'Time Profiler' --launch -- dui run <program>`, export the `time-profile` table and count the leaf addresses inside `Machine.run`; the `CPU Counters` template's bottleneck table splits the cycles into useful work, processing, delivery and discarded work.

## 4. The bridge

- measured: type erasure is what makes the bridge slower than compiled SwiftUI. In the experiment, every node as its own `AnyView` with children in a `ForEach` over indexes cost 37 ms per update at 1,000 rows; typed modifier chains with fixed tuples of slots 29 to 31 ms; a fully typed tree 26 ms; compiled SwiftUI 25 ms.
- measured: in the engine the typed shape gained less than in the experiment: `ui-text-rows` press to frame 57.5 to 49.1 ms, `ui-dashboard` 22.6 to 20.1 ms, screens made mostly of controls unchanged. What remains is one erased `NodeView` per child.
- measured: each distinct typed modifier chain costs about 3.4 KB of runtime metadata that the Swift runtime never frees, and about 20 µs on its first draw. Anything that creates types at run time needs a process-wide budget (`TypedChainBudget`) whose signature covers everything that changes the type, and a fallback past it.
- measured (round 48): building a container's children typed in place, as nested `TupleView`s within one slot per row, reached compiled SwiftUI in the experiment `Benchmarks/experiments/typed-children` (a dashboard search keystroke 19.0 to 20.8 ms against 21.7 to 24.2 for erased slots per child and 19.0 to 20.4 compiled). In the engine, as the default shape, it took first frames down (`ui-text-rows` 69.2 to 60.2 ms, `ui-dashboard` 25.0 to 23.4 ms, `ui-animated-toggle` 5.0 to 3.8 ms) and presses down or within noise (`ui-text-rows` 49.4 to 46.9 ms, `ui-animated-toggle` 25.6 to 20.9 ms, `ui-dashboard` 20.4 to 20.7 and in a second set 21.5 to 19.9 ms). Fewer views is faster on the first frame as well: typed trees did not cost first-frame time for their metadata.
- measured: a typed region's sibling sinks nest and `TailSink` copies every earlier sibling by value, so its stack grows faster than its node count: 32 text nodes took 170 KB in a debug build and 64 took 526 KB; 32 buttons 476 KB debug and 368 KB release, 14 buttons 168 KB and 113 KB. Cap regions by nodes as well as levels, and measure the cap with the largest heads.
- measured (round 48 review): anything built eagerly from inside a typed region must not start another region, or regions stack through view arguments: ten nested through overlays took 1.7 MB in a debug build. Inside a region, `renderView` returns a lazy `NodeView` slot, which kept 45 such levels at one region's stack (79 KB debug, 37 KB release).
- measured: a large generic dispatcher's debug frame is paid once per recursion level: `buildLeaf`'s switch frame was 2.5 KB, and keeping it out of `build` took a 127-modifier chain from 4.1 to 1.6 KB per level. Keep recursive dispatchers small and push big switches into non-inlined leaves.
- Build SwiftUI values through generic functions marked never to be specialized, one small `@inline(never)` function per API: the frame of `build` times the modifier limit must fit the stack (AGENTS.md, Gotchas).
- Do not wrap bridged children in `EquatableView` or `.equatable()` (AGENTS.md, Gotchas).
- confirmed: the bridge calls about 20 small `ViewNode` accessors in `EngineVM` as real calls, because release builds pass no cross-module optimization flag. measured, negative (round 47): `@inlinable` on all 18 public accessors left `view-tree`, `ui-text-rows` and `ui-dashboard` within noise (view 2.59 against 2.64 ms, press 124.9 against 125.7 ms for `view-tree`) and made the release rebuild of `EngineSwiftUI` 0.5 s slower (10.4 against 9.9 s, 15 MB more peak memory). confirmed: PackageDescription 6.4 has no setting for cross-module optimization or `-package-cmo`; only `unsafeFlags` or a `swift build -Xswiftc` option reaches it.

## 5. Resolver and compile stages

- measured (round 47): the resolver throws untyped errors at about 700 sites and probes overloads with `try?`, but `swift_allocError` appeared in none of 8,048 samples of 40 `compile-500-lines` runs (3,801 of them in the resolver). Do not convert to typed throws for speed.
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
