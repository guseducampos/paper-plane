# Lazy rows experiment

Standalone programs that measure what compiled SwiftUI does with a `ForEach` inside lazy containers on macOS 27, so the engine can build rows only when SwiftUI asks for them. Nothing here is part of the engine or the test suite.

```sh
swiftc -O -target arm64-apple-macosx26.0 semantics.swift -o semantics
./semantics <container> <data> <rows> [vary] [nodata] [long settle=ms steps=n by=points]
swiftc -O -target arm64-apple-macosx26.0 cost.swift -o cost
./cost <container> <data> <rows>
.build/release/paperplane bench Benchmarks/experiments/lazy-rows/engine-lazy-simple-rows.swift
```

Containers: `lazyvstack`, `lazyhstack`, `lazyvgrid` (3 columns), `list`, `listsection` (`List { Section { ForEach } }`), `form` (`Form { Section { ForEach } }`), `table`, and `vstack` (eager, for comparison), each in a 400 x 500 point viewport under a counter. Data for `semantics`: `rangecounted` (`ForEach(0..<n, id: \.countedSelf)`, which counts id reads), `identifiable` (structs whose computed `id` counts reads) and `selfid` (`id: \.self` over a `Hashable` struct that counts `hash` and `==`). Rows are 30 points high, or 24 to 72 with `vary`.

`semantics` drives the window from code: it scrolls by setting the `NSScrollView` clip view's origin (SwiftUI's `HostingScrollView` for `ScrollView`, the table's scroll view for `List` and `Table`), jumps with `ScrollViewReader.scrollTo` triggered from the model, and changes data through an `@Observable` model. Each row logs its initializer (one call of the `ForEach` content closure), its `body`, `onAppear`, `onDisappear`, `.task` start and cancellation, an `onChange` of a shared value, the serial of a `@State` box, and a `@StateObject` lease's creation and release. Each phase prints those sets as index ranges, the id reads, and the scroll view's content size and offset. `long` scrolls many steps to find how long offscreen rows keep their state.

`cost` measures main-thread CPU time with `CLOCK_THREAD_CPUTIME_ID`, after a warm-up window: the first frame (hosting view, layout and display), the median of 12 updates of a counter in the same body as the `ForEach` (so the `ForEach` is rebuilt with the same data), the median of 8 inserts at index 0, and the median of 10 scroll steps of 500 points. Rows are `Benchmarks/ui-rows.swift`'s row: an `HStack` with a headline text, a spacer, a `Toggle` bound to `@State`, and an `if`. `bridgekeys` hands `ForEach` a custom collection of `(index, key)` built from an `[Int]`, as a lazy bridge would.

All numbers: M1 Pro, macOS 27.2, Swift 6.4.2, load average 1.3 to 2.8.

## Which rows SwiftUI builds

Correction (round 53, `Benchmarks/experiments/list-rows`): the `List` rows below build 301 rows at the first frame only because this program's row carries `onChange(of: model.tick)`. A compiled macOS `List` of rows without `onChange` builds only the visible rows (22 in this frame), though its content closure still runs for rows 0 to 199 and the last 101. The `List` numbers in this file, and the jump that builds every row up to the target, describe rows with `onChange`.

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

`engine-lazy-simple-rows.swift` (a `Text` with a frame per row) and `engine-lazy-toggle-rows.swift` (the toggle row above) in a `LazyVStack`, release `paperplane bench`, view build / rebuild / press to frame, ms:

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

## iOS 27.2 simulator

`semantics-ios.swift` is `semantics.swift` as an iOS app, with the same rows, phases and output, run on the iPhone 17 simulator (iOS 27.2) from a `swiftc -O` build:

```sh
Benchmarks/experiments/lazy-rows/run-ios.sh <container> <data> <rows> [vary] [nodata] [cost] [long settle=ms steps=n by=points]
```

The script builds the app into `.build/ios/lazy-rows/LazyRows.app` (rebuilt only when the source or toolchain changes), installs it on the existing iPhone 17, launches it with the arguments, prints its stdout and waits for `done`. It follows `Scripts/ios-common.sh`: it boots the device only if nothing is booted and shuts it down only if it booted it, so boot it first when running many cases. Containers are those of the macOS program except `table`. The program scrolls by setting `contentOffset` on the largest `UIScrollView` in the window (`HostingScrollView` for `ScrollView`, the collection view for `List` and `Form`), and drives phases from an async task on the main actor that sleeps between steps. Rows are 30 points high, but `List` and `Form` add their own insets, so their rows are about 52 points and 8 or 9 fill the 500-point viewport. `cost` adds the median main-thread CPU of 12 counter updates.

Two checks were added for the lease question. The `@State` box logs its release when its serial was ever seen in a `body`, and every `body` logs the box and lease serials together. At the end, `verdict` counts four disagreements over the whole run: a `body` showing a kept box after that row's lease was released, a `body` showing a fresh box while the previous lease is still alive, a box seen with two leases or a lease with two boxes, and a box and lease that were not released in the same run-loop turn (or only one of them was released). The `@State` box here is created in `init` with `State(initialValue:)`, so "boxes made" counts every initializer call, where the macOS program's property default counts one per new row.

Load average 2 to 6 for the numbers below (the first matrix ran while the simulator's boot pushed it to 100; every count matched except a few phases of `LazyHStack` where an update landed one phase later). Simulator CPU timings are indicative only.

### Lease and state lifetime

Disagreements in every run, of every kind above: **0**. Leases made and released, and box releases, per run:

| Container | Range, 1,000 / 10,000 | `Identifiable`, 1,000 / 10,000 | Varying heights | Long scrolling, 120 steps of 500 points, 10,000 rows |
|---|---|---|---|---|
| `LazyVStack` | 112 made, 35 released, 0 disagree (both N) | 148 / 71, 0 (both N); `id: \.self` 148 / 71, 0 | 101 / 55, 0 | 2,034 / 1,716, 0; also 0 with steps of 250 and 2,000, settle 10 and 200 ms, and varying heights (1,272 / 1,073) |
| `LazyHStack` | 37 / 13, 0 | 49 / 25, 0 | – | 677 / 572, 0 |
| `LazyVGrid` | 342 / 139, 0 | 411 / 209, 0 | 198 / 101, 0 | 6,102 / 5,148, 0 |
| `List` | 68 / 28, 0 | 81 / 41, 0; `id: \.self` 81 / 41, 0 | 68 / 40, 0 | 1,014 / 952, 0; also 0 with steps of 2,000 and settle 200 ms |
| `List { Section }` | 67 / 25, 0 | 80 / 40, 0 | – | 1,014 / 952, 0 |
| `Form` | 67 / 25, 0 | 80 / 40, 0 | – | 1,014 / 952, 0 |

Every lease release came in the same run-loop turn as its box's release, at most one event apart, and every row that came back after its lease was released showed a fresh serial and a new lease. So on iOS too, a `@StateObject` at a row's root lives exactly as long as the row's `@State`.

### Which rows SwiftUI builds

| Container | First frame (1,000 and 10,000 alike) | Scrolling 250 points | Prefetch | Jump with `scrollTo` to index 500 | Data change |
|---|---|---|---|---|---|
| `LazyVStack` | rows 0 to 16, the visible ones | newly visible rows only | none | reads ids to 500, builds the 18 rows there | insert at 0: 1 body for the new row, the content closure for all 50 built rows |
| `LazyHStack` | rows 0 to 4 | newly visible only | none | builds 6 | 1 body |
| `LazyVGrid` | cells 0 to 50 | newly visible grid rows | none | reads 567 ids, builds 54 cells | 1 body |
| `List` | rows 0 to 8: the 8 visible and one more | newly visible rows and one more | exactly one row past the bottom, built without `onAppear` | builds 11 rows there, nothing between | 1 body |
| `List { Section }` | rows 0 to 9 | same as `List` | one row | builds 11 | 1 body |
| `Form` | rows 0 to 9, lazy like `List { Section }` | same | one row | builds 11 | 1 body |

The content closure runs twice per new row in every container, as on macOS. With varying heights, `LazyVStack` built rows 498 to 510 for a jump to index 500, at 23,352 points where the real offset is 24,000, and built 994 to 1,009 for the last row in one pass, with no rows built and dropped on the way; `List` built 9 and 11 rows. A jump never built rows between the start and the target in any container.

### How long a row keeps its state

| Container | Scrolled out and back, a few steps | After long scrolling (10,000 rows, 120 steps) | Offscreen kept rows when shared state changes |
|---|---|---|---|
| `LazyVStack` | kept | the rows of about the last 20 layout passes: 167 kept after steps of 250 points, 317 after 500, 335 after 2,000, 198 with varying heights. The same with 10 or 200 ms between steps, so not time-based | `body` and `onChange` for every kept row (50 of 50; 317 after long scrolling) |
| `LazyHStack` | kept | 106 rows, about 19 passes | every kept row |
| `LazyVGrid` | kept | 951 cells, about 19 passes | every kept cell |
| `List`, `List { Section }`, `Form` | kept while scrolling | about the last 6 or 7 passes: 60 rows after steps of 500, 80 after 2,000, plus a few scattered early rows (2, 4, 6, 8, 10). Same with 200 ms between steps | every kept row (26 of 26; 65 after long scrolling) |

`List`, `List { Section }` and `Form` also drop offscreen rows' state on a data change: after scrolling 1,000 points and back, inserting at index 0 released rows 9 to 13 and removing row 0 released row 25, and replacing every id released the old rows in the same update. In the lazy stacks and grids, rows whose ids left the data kept their state until the next update (released when a later, unrelated insert ran), and no data change released a row that was still in the data.

### Lifecycle

| Container | `onAppear` / `onDisappear` | `.task` | After a data change |
|---|---|---|---|
| Lazy stacks and grids | exactly the rows entering and leaving the visible area, in the same update that builds them | starts on appear, cancelled on disappear, starts again on reappear while the state is kept (no `body` runs) | insert at 0: the new row appears, the row pushed off the bottom disappears; replace all ids: 17 old rows disappear, 17 new appear, 34 bodies |
| `List`, `List { Section }`, `Form` | visible rows only; the prefetched row appears when it scrolls in | same | same, 9 bodies for replace all |

### Id evaluations

Ids read on the first frame, per parent update with unchanged data, and per data change, at 1,000 rows (10,000 where it differs). Range rows use `id: \.countedSelf`.

| Container | First frame | Parent update, range / `Identifiable` | Insert at 0 | Remove at 0 | Range append or remove last |
|---|---|---|---|---|---|
| `LazyVStack` | 89 at both N | 0 / 34 | 122 | N + 69 | 86 |
| `LazyVStack`, `id: \.self` | 523 `hash`, 567 `==` at both N | 136 hashes | – | – | – |
| `LazyHStack` | 29 | 0 / 10 | 40 | N + 21 | 28 |
| `LazyVGrid` | 267 | 0 / 102 | 358 | N + 205 | 254 |
| `List` | N + 80 | 0 / N + 11 | N + 84 | 2 N + 48 | N + 74 |
| `List { Section }`, `Form` | N + 83 | 0 / N + 11 | N + 84 | 2 N + 48 | N + 74 |

A parent update over an unchanged range reads no ids in any container, on iOS and on macOS (checked again on macOS 27.2: 0 for range, 34 for `Identifiable` in `LazyVStack`); the macOS table above is for `Identifiable`.

### Cost per update

Main-thread CPU in the simulator, ms, median of 12 counter updates / one scroll step of 250 points. Indicative only.

| Container | 1,000 rows | 10,000 rows |
|---|---|---|
| `LazyVStack`, range | 2.8 / 3.0 | 5.3 / 3.0 |
| `LazyVStack`, `Identifiable` | 3.2 / 3.0 | 4.5 / 3.0 |
| `List`, range | 5.2 / 10 | 5.1 / 11 |
| `List`, `Identifiable` | 2.8 / 10 | 1.2 / 10 |

The program starts measuring after the first frame, so first-frame cost was not measured.

### Where iOS differs from macOS

- `List` is lazy and bounded by the screen: 9 rows at the first frame at any N, where macOS builds 301 (the first 200 and the last 101) and every row between the window and a `scrollTo` target. A jump builds only the rows at the target.
- `Form` is lazy, like `List { Section }`, where macOS builds and appears all N rows.
- `List` prefetches exactly one row below the visible ones, built without `onAppear`; lazy stacks and grids prefetch nothing on either platform.
- `List` keeps far fewer offscreen rows: about 60 to 80 (6 or 7 passes) plus a few scattered early ones, where macOS kept about 350.
- `List`, `List { Section }` and `Form` drop offscreen rows' state on data changes too, not only while scrolling, and release removed rows in the same update; lazy stacks release removed rows one update later.
- `List` reads N + 80 ids at the first frame (macOS N + 324) and N + 11 per parent update with `Identifiable` data (macOS N + 323).
- `List` rows are about 52 points for a 30-point row, because of the platform's row insets.
- A jump to the last row with varying heights landed in one pass in `LazyVStack`, where macOS built rows 951 to 963 first and corrected.
- Everything else matched macOS: lazy stack and grid first frames, prefetch, id counts, the 20-pass cache of `LazyVStack` and its independence from time, lifecycle timing, re-running kept offscreen rows on shared state changes, and the lease following row state exactly.

## Where SwiftUI's own id reads pass a frame

`cap.swift` draws a `LazyVStack` whose `ForEach` runs over a collection like the bridge's (an index and an `Int` key per element, computed from a range or read from an `[Int]`), and times main-thread CPU for the first frame, an update, `scrollTo` the last row and back, and removing the first row. Release build, M1 Pro, load average about 1.5, ms:

| Rows | Data | First frame | Update | `scrollTo` last | Back | Remove first |
|---|---|---|---|---|---|---|
| 100,000 | range | 11.7 | 5.0 | 40.4 | 12.6 | 7.0 |
| 100,000 | keys | 10.2 | 7.7 | 41.5 | 5.3 | 29.5 |
| 300,000 | range | 10.9 | 6.4 | 69.0 | 3.8 | 25.8 |
| 300,000 | keys | 10.7 | 6.5 | 62.6 | 4.6 | 66.3 |
| 1,000,000 | range | 10.9 | 6.3 | 150.6 | 6.5 | 59.0 |
| 1,000,000 | keys | 9.9 | 6.8 | 161.4 | 6.0 | 223.2 |

A jump to the end reads every id before it, and removing a row reads them all, so both grow with the row count in compiled SwiftUI itself: past about 40,000 rows they take more than a frame. The engine caps a lazy `ForEach` at 100,000 rows (`maximumLazyRows`), where they take 30 to 40 ms, about what a compiled 1,000-row eager `VStack` takes for one update; at 1,000,000 a removal would hold the main thread for a fifth of a second.

`unary` (not committed, in the round's notes) showed why the bridge draws each row inside `_UnaryViewAdaptor`: with 4,000 rows, `scrollTo` row 2,500 built 8 row bodies for plain rows and for rows wrapped as `_UnaryViewAdaptor(AnyView(...))` or `VStack { AnyView(...) }`, but 2,500 for rows drawn as an `AnyView`, because SwiftUI has to build an element whose view count its type does not tell, to count it.

## Where a far jump lands on iOS

`probe/wrapper-ios.swift` draws 4,000 rows of 24 to 72 points in a `LazyVStack` in a 300 by 220 point `ScrollView` and, two seconds after launch, calls `scrollTo` on the last row with a `.top` anchor; three seconds later it prints the global frame of rows 3,990 to 3,999 and of their text, and how many row bodies the jump built. Its modes add the layers the bridge wraps around a row one at a time: 0 the plain row, 1 `_UnaryViewAdaptor` around a child view, 2 that plus a `@StateObject` lease, 3 that plus a size-recording `Layout`, 4 that plus `AnyView` content, 5 mode 4 without the adaptor, 6 the child view alone, 7 the adaptor around the plain row. `probe/run-probe.sh <mode>...` builds it with `swiftc -O` as a simulator app and runs each mode on the "iPhone 17" simulator through `Scripts/ios-common.sh`.

On iOS 27.2, the compiled app itself lands in one of two places, 0.687 points apart, depending on the launch: row 3,995 at y 296.3133 with 10 row bodies built for the jump, or at y 297.0000 with 20. None of the layers changed which of the two a launch lands in. The compiled app is therefore not stable for this jump, and the bridge's wrappers do not explain the third of a point by which the engine's rows sat lower than the `swiftc` build's in `Scripts/test-ios.sh compare`. The engine's content height and offset after the jump were not measured against the `swiftc` build.

## What a process remembers between lists

`warm.swift` shows programs one after another in one process, each in a new 300-point-wide off-screen window that is closed before the next: `jumps` is `Conformance/Interactive/lazy-rows-scroll-to-the-last-row-with-varying-heights.swift` (4,000 rows of 24 to 72 points, `scrollTo` rows 2,500, 3,999 and 0 with a `.top` anchor), `writes` the same list with the `onAppear` writes of `lazy-rows-scroll-to-a-far-row-with-varying-heights.swift`, and `toggles` the toggle rows of `lazy-rows-toggle-state-after-15-scroll-steps.swift` scrolled 15 steps of 600 points. After each jump it prints the rows whose `body` ran and the scroll view's offset and content height.

```sh
swiftc -O -target arm64-apple-macosx26.0 warm.swift -o warm
./warm jumps jumps jumps
./warm writes jumps
./warm toggles jumps
```

The jump to the last row realized rows 3,976 to 3,981 and then 3,994 to 3,999, offset 168,007 and content 168,227 points, when `jumps` was the first list of its row type in the process: alone, and after `toggles`. It realized 3,965 to 3,970 and then 3,995 to 3,999, offset 167,475 and content 167,695, every time a list of the same row type had been shown before, after `jumps` or `writes`. So compiled SwiftUI keeps a lazy stack's size estimate per row view type for the life of the process, and the engine, whose lazy rows all draw through the same bridge types, sees every earlier lazy program as the same row type.

