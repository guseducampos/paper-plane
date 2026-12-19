# Compiler and toolchain evidence

## Release build instrumentation

- measured: `swift test -c release` rebuilds `.build/release` with `-enable-testing`, and a `paperplane` from that build ran `vm-state-writes` in 118 ms against 98 ms, and the base's `vm-loop-and-recursion` in 1,980 ms against 1,918 ms. Rebuild with `swift build -c release` before copying or measuring a binary.

## Resolution and generated code

- measured (round 47): the resolver throws untyped errors at about 700 sites and probes overloads with `try?`, but `swift_allocError` appeared in none of 8,048 samples of 40 `compile-500-lines` runs (3,801 of them in the resolver). Do not convert to typed throws for speed.
- Never write a large array or dictionary literal in generated Swift ([generator measurements](../../../../Sources/BindingGenerator/BindingGenerator.md#what-it-builds)).

## Swift 6.2 through 6.4

These observations apply to the tested SDK and deployment targets. Recheck them when either changes.

- confirmed: `UniqueArray`, `UniqueBox`, `Ref`, `MutableRef`, `Iterable` and `String.isTriviallyIdentical` need macOS and iOS 27. The minimum here is 26.
- `InlineArray` (usable on 26) fits fixed-size tables only. `ViewNode.arguments` varies in length.
- Noncopyable types and `consuming`/`borrowing`: the VM's frames, heap and handles are already raw pointers with manual counts, so there is no ARC traffic left in `run` (confirmed: no `swift_retain` call sites there).
- `@specialized` (SE-0460) pre-specializes listed types only. It cannot help types assembled at run time.
- Concurrency additions (`nonisolated(nonsending)`, default main-actor isolation, `Observations`) change annotations, not cost, for code that always runs on the main actor. `Task.immediate` is already used.
- `@_noLocks`, `@_noAllocation` and the performance-annotation flags are underscored or hidden. Do not rely on them.
- The 6.2 to 6.4 release notes name no compiler or runtime speed-up that arrives without a source change.
