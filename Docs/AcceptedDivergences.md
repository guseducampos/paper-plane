# Accepted rendering differences

Every accepted program must compile with `swiftc`. The owner approved only the cases below. A disabled comparison or an entry in [Pending](Pending.md) alone does not grant an exception. Fix or reject new differences unless the owner approves them and a reproducing program documents the behavior.

## Erased generic views

Content is built at each placement, so a view argument or content closure with side effects can run later or more often than in a compiled build. Keep those effects out of rendering comparisons. State inside the content normally belongs to its placement.

A modifier's `content` or a View extension's `self` is already built where the modifier is applied. If a generic view hides, repeats or conditionally places it, the engine keeps one state where SwiftUI may reset or duplicate it. See the [disabled comparison program](../Conformance/KnownDivergences/modifier-content-hidden-by-a-generic-view.swift).

Erasure changes neither type checking nor builder inference. Keep each type parameter distinct, distinguish `Content` from `() -> Content`, honor `@ViewBuilder` only where written and wrap a view only where Swift would infer the parameter. Reject operations requiring a concrete type, such as `Content.self`. See the [resolver guide](../Sources/EngineResolve/EngineResolve.md).

## Lazy rows

On 2026-11-28 the owner approved on-demand rows in eligible lazy stacks and grids, lists and iOS forms. The host opts in with `ProgramSession(lazyRows: .onDemand)`. Keep rows eager when [eligibility checks](../Sources/EngineResolve/ResolveLazyRows.swift) fail. The [VM](../Sources/EngineVM/EngineVM.md#lazy-rows) owns leases and generation keys. The [bridge](../Sources/EngineSwiftUI/EngineSwiftUI.md#row-identity) preserves each container's row structure.

### Scheduling

- **Deferred rows.** A row requested while a batch is parked or past the turn budget can draw an empty placeholder until built. The normal budget is 16,000 steps and 4 ms. The first sizing row can use 200,000 steps within 12 ms. See `aRequestDuringAParkedBatchIsDeferredAndTheBatchBuildsTheRow` and `rowsPastTheTurnBudgetWaitForTheNextTurn` in [LazyRowTests](../Tests/EngineTests/LazyRowTests.swift).
- **Animation groups.** A row first realized during an earlier animation group uses the batch's final state. See `aRowRealizedDuringAnEarlierAnimationGroupIsBuiltFromTheFinalState` in the same suite.

### Offscreen state and scrolling

- **Extra layout passes (2026-11-29).** Deferred rows add layout passes. SwiftUI can discard offscreen state earlier and scroll positions may differ until deferred rows reach their real size. The forced-deferral comparison measured 47 leases against 347 after fifteen 600-point scrolls. State must survive while the lease lives and be freed on release. See `lazyRowStateAfterFifteenStepsOfDeferredRows` and `forcedDeferralKeepsStateWhileTheLeaseLives` in [ConformanceTests](../Tests/ConformanceTests/ConformanceTests.swift).
- **Shared scroll estimates (2026-11-29).** SwiftUI caches estimates by row view type across the process. Programs share bridge row types, so a previous program can shift a later far jump by about one pixel. See the [compiled probe](../Benchmarks/experiments/lazy-rows/warm.swift) and `lazyRowJumpToTheLastRowInAFreshProcess`, which isolates the comparison with `paperplane steps`.
- **List cell reuse (2026-11-30).** Compiled lists keep root state through modifiers but can drop a view's state inside a container. The engine keeps all row state while leased, or while in the tree for eager rows. See the [cell reuse program](../Conformance/KnownDivergences/list-row-state-inside-a-container-after-cell-reuse.swift).

Changes in captured values can also affect offscreen state. [Capture comparisons](../Sources/EngineVM/EngineVM.md#lazy-rows) stop at 4,096 values, 1 MiB of text or 64 levels, with a shape depth limit of 12. Differences involving custom equality, complex values or comparison budgets remain [open questions](Pending.md), outside these exceptions.

## Updates spanning frames

On 2026-11-29 the owner accepted that a chain of `onAppear` actions showing more views can exceed a VM slice. The engine yields to keep the main thread responsive. A chain that completes in one compiled frame can span several engine frames, restarting SwiftUI's two-call `onChange` limit in each frame. See the [reproducing program](../Conformance/KnownDivergences/on-appear-chain-spans-frames.swift) and [update rules](../Sources/EngineSwiftUI/EngineSwiftUI.md#update-ordering).

## iOS navigation

The session chooses the [presentation mode](../Sources/EngineSwiftUI/EngineSwiftUI.md#presentation-boundaries). These exceptions concern callback order for `navigationDestination(isPresented:)` and `navigationDestination(item:)`.

- **Contained navigation (2026-11-30).** The engine-drawn stack on iOS follows the macOS compiled order for `onAppear`, `onDisappear`, `onChange` and `didSet`. The macOS harness verifies that order. [Pending](Pending.md) records the nine programs with platform differences.
- **Native navigation (2026-12-01).** When one action closes a state-driven destination and opens another, the new screen can appear before the old screen disappears. With a link pushed above the old screen, the old screen can also receive an extra appear and disappear pair. Compiled iOS dismisses the old screen first. Frames must still match.

The native cases cover [a swap](../Conformance/Interactive/navigation-destination-swapped-in-one-action.swift), [observed flags](../Conformance/Interactive/navigation-destination-observed-flags-swap.swift), [reverse order](../Conformance/Interactive/navigation-destination-observed-flags-swap-in-the-other-order.swift), [a sibling](../Conformance/Interactive/navigation-destination-observed-flags-swap-on-a-sibling.swift), and a link above the destination in [one order](../Conformance/Interactive/navigation-destination-observed-flags-swap-under-a-link.swift) and [the other](../Conformance/Interactive/navigation-destination-observed-flags-swap-under-a-link-in-the-other-order.swift).
