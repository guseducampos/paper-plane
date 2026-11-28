# Lazy rows experiment

Standalone programs that measure what compiled SwiftUI does with a `ForEach` inside lazy containers on macOS 27, so the engine can build rows only when SwiftUI asks for them. Nothing here is part of the engine or the test suite.

```sh
swiftc -O -target arm64-apple-macosx26.0 semantics.swift -o semantics
./semantics <container> <data> <rows> [vary] [nodata] [long settle=ms steps=n by=points]
swiftc -O -target arm64-apple-macosx26.0 cost.swift -o cost
./cost <container> <data> <rows>
.build/release/dui bench Benchmarks/experiments/lazy-rows/engine-lazy-simple-rows.swift
```

Containers: `lazyvstack`, `lazyhstack`, `lazyvgrid` (3 columns), `list`, `listsection` (`List { Section { ForEach } }`), `form` (`Form { Section { ForEach } }`), `table`, and `vstack` (eager, for comparison), each in a 400 x 500 point viewport under a counter. Data for `semantics`: `rangecounted` (`ForEach(0..<n, id: \.countedSelf)`, which counts id reads), `identifiable` (structs whose computed `id` counts reads) and `selfid` (`id: \.self` over a `Hashable` struct that counts `hash` and `==`). Rows are 30 points high, or 24 to 72 with `vary`.

`semantics` drives the window from code: it scrolls by setting the `NSScrollView` clip view's origin (SwiftUI's `HostingScrollView` for `ScrollView`, the table's scroll view for `List` and `Table`), jumps with `ScrollViewReader.scrollTo` triggered from the model, and changes data through an `@Observable` model. Each row logs its initializer (one call of the `ForEach` content closure), its `body`, `onAppear`, `onDisappear`, `.task` start and cancellation, an `onChange` of a shared value, the serial of a `@State` box, and a `@StateObject` lease's creation and release. Each phase prints those sets as index ranges, the id reads, and the scroll view's content size and offset. `long` scrolls many steps to find how long offscreen rows keep their state.

`cost` measures main-thread CPU time with `CLOCK_THREAD_CPUTIME_ID`, after a warm-up window: the first frame (hosting view, layout and display), the median of 12 updates of a counter in the same body as the `ForEach` (so the `ForEach` is rebuilt with the same data), the median of 8 inserts at index 0, and the median of 10 scroll steps of 500 points. Rows are `Benchmarks/ui-rows.swift`'s row: an `HStack` with a headline text, a spacer, a `Toggle` bound to `@State`, and an `if`. `bridgekeys` hands `ForEach` a custom collection of `(index, key)` built from an `[Int]`, as a lazy bridge would.

All numbers: M1 Pro, macOS 27.2, Swift 6.4.2, load average 1.3 to 2.8.

## Which rows SwiftUI builds

1,000 rows unless noted. "Bodies" counts `body` calls; the content closure ran twice per new row in every lazy container.

| Container | First frame | Scrolling 250 points | Prefetch | Jump with `scrollTo` to index 500 | Data change (insert at 0, rows 0 to 49 built) |
|---|---|---|---|---|---|
| `LazyVStack` | rows 0 to 16, exactly the visible ones | the newly visible rows only | none | reads ids 0 to 500, builds only the 18 rows on screen there | 1 body (the new row); the content closure runs for all 50 built rows |
| `LazyHStack` | rows 0 to 4 (visible) | newly visible only | none | reads ids to 500, builds 6 | 1 body |
| `LazyVGrid` | cells 0 to 50 (visible grid rows) | newly visible grid rows | none | reads 567 ids, builds 54 cells | 1 body |
| `List` | 301: rows 0 to 199 and the last 101 (at 10,000 rows: 0 to 199 and 9,899 to 9,999), with `onAppear` only for 0 to 20 | none: rows were built at the first frame | the 200-row window | builds every row between the built window and the target: 400 bodies for index 500, 299 more for the last row | 1 body |
| `List { Section }` | same as `List` (300) | none | same | same | 1 body |
| `Table` | 20 visible rows | newly visible rows | none | builds 22 rows there | 1 body |
| `Form` (macOS) | all 1,000, and `onAppear` for all 1,000 | not scrollable in this frame | n/a | n/a | n/a |
| `VStack` (eager) | all 1,000, `onAppear` for all | none | n/a | none | 1 body |

With varying heights (`vary`), `LazyVStack` built rows 498 to 510 for a jump to index 500, at an estimated offset of 23,388 points where the real offset is 24,000, and a jump to the last row built 951 to 963, then corrected and built 988 to 999.

`scrollTo` an id of the right type that no row has read every id and built nothing in `LazyVStack`, and built every unbuilt row in `List`. Passing the id wrapped in `AnyHashable`, so no row matched by type, made `LazyVStack` build all 932 unbuilt rows without scrolling.

## How long a row keeps its state

| Container | Scrolled out and back, a few steps | After long scrolling | Offscreen built rows when shared state changes |
|---|---|---|---|
| `LazyVStack` | kept (50 built rows kept over 4 steps) | evicted: the rows realized in about the last 20 layout passes keep state, the rest reset. 167 rows kept after 120 steps of 250 points, 317 after steps of 500, 336 after steps of 2,000 or 5,000, 224 with varying heights. Not time-based: the same with 10, 40 or 200 ms between steps | `body` and `onChange` run for every built row, visible or not (50 of 50; 337 after long scrolling) |
| `LazyHStack` | kept | (not measured, same type as `LazyVStack`) | all built rows |
| `LazyVGrid` | kept | evicted: 919 cells kept (about 17 passes) | all built cells |
| `List` | kept | evicted, scattered: about 350 rows kept; rows 13 to 25 reset after two jumps | all built rows (301) |
| `Table` | reset within a screen: rows reused as cells, state lost 10 to 15 rows outside the visible range | reset | visible and a few cached rows |
| `Form`, `VStack` | kept, all rows live | kept | every row (1,000) |

In every container, a `@StateObject` lease created at the row's root was released exactly when the row's state was dropped, and created again when the row came back with fresh state: SwiftUI's own storage decides row lifetime, and a bridge can follow it without modelling each container's cache.

## Lifecycle

| Container | `onAppear` / `onDisappear` | `.task` | After a data change |
|---|---|---|---|
| Lazy stacks and grids | exactly the rows entering and leaving the visible area, in the same update that builds them | starts on appear, cancelled on disappear, starts again on reappear while the state is kept | insert at 0: the new row appears, the row pushed off the bottom disappears; replace all ids: 17 old rows disappear, 17 new appear, 34 bodies run |
| `List`, `Table` | visible rows only, though `List` built 300 | same | same |
| `Form` (macOS), `VStack` | every row at the first frame | every row | inserted rows appear |

## Id evaluations

Ids read on the first frame, per parent update with unchanged data, and per data change.

| Container | First frame | Parent update | Insert at 0 | Remove at 0 |
|---|---|---|---|---|
| `LazyVStack` | 89 at 1,000, 10,000 and 100,000 rows (5 per built row) | 34 (2 per built row) | 122 | 1,069 (all rows) |
| `LazyVStack`, `id: \.self` | 523 `hash` and about 600 `==` at 1,000 and 10,000 rows | 136 hashes | 476 | 1,424 |
| `LazyVGrid` | 267 | 102 | 358 | 1,205 |
| `List` | N + 324 (10,324 at 10,000) | N + 323 | 2.3 N | 2.3 N |
| `Table` | 1.6 N | 0 | 5 N | 5 N |
| `VStack`, `Form` | N | N | 2 N | 2 N |

So lazy stacks and grids read ids only near built rows, except when a removal or move makes the diff read them all; `List` and `Table` read every id on the first frame, and `List` on every update.

## Content size

`LazyVStack` sizes its content from the rows it has measured: 30,000 points for 1,000 uniform rows of 30, exact. With heights of 24 to 72 (mean 48, so 48,000 points), it estimated 45,038 at the first frame and 47,009 after visiting the end; the knob followed. `List` estimated 24,997 for 30,000 points of uniform rows and grew to 26,163 as rows were measured, with offsets after a jump off by up to 10 points.

## Cost per update as the row count grows

Main-thread CPU, ms: first frame / counter update (median) / insert at 0 (median) / scroll by 500 points (median). The insert column was added in a second set of runs, so a row's insert comes from a different run than its other numbers. Updates vary between 1.2 and 11 ms run to run, so read the medians against each other only.

| Container | 1,000 rows | 10,000 rows | 100,000 rows |
|---|---|---|---|
| `LazyVStack`, range | 54 / 4.4 / 5.4 / 43 | 58 / 6.6 / – / 40 | 53 / 7.0 / 4.0 / 40 |
| `LazyVStack`, `Identifiable` | 45 / 5.4 / 18 / 41 | 63 / 6.6 / 18 / 42 | 39 / 5.3 / 14 / 40 |
| `LazyVStack`, bridge-like key collection | 54 / 5.4 / 18 / 40 | – | 56 / 1.5 / 14 / 39 |
| `LazyVGrid`, `Identifiable` | 93 / 7.1 / – / 70 | 90 / 10.2 / – / 72 | 86 / 6.0 / – / 68 |
| `LazyHStack`, `Identifiable` | 21 / 1.9 / – / 13 | 22 / 3.9 / – / 14 | 25 / 4.1 / – / 15 |
| `List`, range | 74 / 8.8 / 12.7 / 45 | 69 / 5.6 / – / 41 | 89 / 6.3 / 43 / 44 |
| `List`, `Identifiable` | 78 / 7.6 / 20 / 44 | 57 / 7.5 / 17 / 45 | 84 / 8.2 / 29 / 44 |
| `Table`, `Identifiable` | 84 / 4.7 / 17 / 18 | 83 / 5.7 / 94 / 27 | 104 / 4.7 / 5,106 / 22 |
| `VStack`, range | 1,359 / 38 / – / 22 | – | – |
| `VStack`, `Identifiable` | 1,343 / 34 / 157 / 23 | – | – |
| `VStack`, range, 200 / 3,000 rows | 286 / 15 (200) | 4,376 / 110 (3,000) | – |
| `Form`, range, 200 / 1,000 rows | 257 / 13 (200) | 1,281 / 37 (1,000) | – |

Lazy stacks and grids are independent of N, for updates, inserts and scrolling. `List` updates are close to flat but its first frame and inserts grow with N (it reads every id). `Table` inserts grow faster than linearly: 5.1 s each at 100,000 rows. A scroll step's cost is building the new rows, about 2.4 ms per toggle row here.

## The engine today, for comparison

`engine-lazy-simple-rows.swift` (a `Text` with a frame per row) and `engine-lazy-toggle-rows.swift` (the toggle row above) in a `LazyVStack`, release `dui bench`, view build / rebuild / press to frame, ms:

| Rows | Simple rows | Toggle rows |
|---|---|---|
| 250 | 0.38 / 0.33 / 8.6 | 0.96 / 0.88 / 7.9 |
| 1,000 | 1.50 / 1.26 / 11.6 | 3.83 / 3.47 / 11.9 |
| 2,000 | 2.88 / 2.52 / 10.4 | stops at the 20,000-node limit |
| 4,000 | 5.94 / 4.98 / 22.0 | stops |
| 6,000 | stops at the 20,000-node limit | stops |

A scratch probe (not committed) timed the stages separately, median of 30 rebuilds, and counted instructions with `/usr/bin/time -l` between row counts:

| Per row and update | VM run | Tree read | Sharing with the previous tree | Instructions (run + read / sharing) |
|---|---|---|---|---|
| Simple row | 0.49 µs | 0.57 µs | 1.0 µs | about 19,000 / 11,000 |
| Toggle row | 1.09 µs | 1.9 µs | 2.4 µs | about 54,000 / 26,000 |

Building only the keys of 100,000 rows in a VM loop (`for item in items { keys.append(item.id) }`) cost 14 ns per row. A re-entrant call into the machine through the custom shape path mechanism, with a one-rectangle path, took 1.0 to 1.3 µs when the machine was idle and 1.0 µs with an action parked between slices. Building `sharingRows`' key table only when a row moved saved 3% to 11% of sharing.
