# Lifecycle updates experiment

What a compiled SwiftUI program does with the `onAppear`, `onDisappear`, `.task` and `onChange` actions SwiftUI delivers in one update, what the engine does with the same programs, and what a prototype that folds those actions into one batch changes. Nothing here is part of the engine or the test suite.

```sh
swiftc -O -parse-as-library -target arm64-apple-macosx26.0 compiled.swift -o compiled
./compiled <mode> [options]
Benchmarks/experiments/lifecycle-updates/run-ios.sh <mode> [options]
cp host.swift /tmp/x/main.swift && swiftc -O /tmp/x/main.swift engine/appear-state.swift -o app && ./app click
PAPER_PLANE_PROBE=1 PAPER_PLANE_FOLD=none|marker PAPER_PLANE_BOXED=1 <scratch paperplane> time engine/appear-state.swift '[0]'
```

`compiled.swift` hosts one probe view in an off-screen window, logs every action and every `body` evaluation of the view that reads the written state, prefixed with the number of main run-loop turns so far (a `CFRunLoopObserver` on before-waiting, ordered last), and drives the window from code. Modes: `appear` (17 rows appear when a gate opens; `first` shows them in the first frame), `observable`, `task`, `scroll` (a `LazyVStack` scrolled one screen twice), `changewrites`, `geometry`, `click` (a real mouse event on a button, `rows=10`), `anim` (`withAnimation` in odd rows; `block` in the last half; `oneaction` writes the same six times from one action), `chain` (`levels=`, `width=`), `cache` (the program of `Conformance/Interactive/lazy-rows-state-cache-boundary.swift` with a `@StateObject` lease per row, scrolled 25 steps of 600 points, `steps=` to change that; `nowrites`, `custom`, `sametag`, `nostorage`, `twocaptures`, `samecapture`, `boxedcapture`, `anystack`, `conditionalrow`, `wrap=<kind>`, `directinner`, `directswitch`, `directswitchreads`, `directswitcheq`, `directslot`, `indexedeq` and `tensiblings` change how the `ForEach` is written or what sits between it and the lazy stack), and `selffeed` (`deferred` postpones each `onAppear` write by one SwiftUI pass). `run-ios.sh` builds the same file as an iOS app and runs it on the existing iPhone 17 (iOS 27.2) like `lazy-rows/run-ios.sh`.

`engine/` holds the same cases as standalone programs, each a valid `swiftc` program with a Show button. `host.swift` compiles any of them with `swiftc` into an app that clicks the button or scrolls, so both builds print from one source. `prototype.diff` is the uncommitted scratch change the engine numbers come from: counters printed with `PAPER_PLANE_PROBE=1` (batches, root renders, publishes, `ProgramView` bodies as SwiftUI updates that consume a tree, rests, lazy row layout calls, turn markers interleaved with program output), fold modes chosen by `PAPER_PLANE_FOLD` (`async`, `perform`, `token`, `marker`), and `PAPER_PLANE_BOXED=1`, a lazy rows closure that captures only stable values.

M1 Pro, macOS 27.2.1, Swift 6.4.2, release builds, load average below 4 for every timing.

## Compiled programs

macOS 27.2 and the iOS 27.2 simulator gave the same order, counts and values in every case. Everything below happened in one run-loop turn, so in one frame.

| Case | Order | Body runs | `onChange` |
|---|---|---|---|
| 17 rows appear, `@State` counter | body (0), then `onAppear` of rows 16, 15, ..., 0, each seeing the writes before it (0 to 16), then body (17), then `onChange` | 2 | once, 0 -> 17 |
| Same in the first frame | same, all in turn 0 | 2 | once, 0 -> 17 |
| `@Observable` counter | same | 2 | once, 0 -> 17 |
| `onAppear` and `.task` on each row | appear 16, task 16 starts (sees 1), appear 15, task 15 (sees 2), ..., task 0 (sees 17): a `.task` starts synchronously right after its view's `onAppear` | 2 | count 0 -> 17, started 0 -> 17 |
| `LazyVStack` scrolled one screen | `onDisappear` of the 10 rows leaving, then `onAppear` of the 10 entering, each group in no fixed order, then body | 1 per step | appeared 10 -> 20, disappeared 0 -> 10 |
| `onChange` that writes state | appears, body (17, 0), `onChange` count 0 -> 17 writes echo, body (17, 170), `onChange` echo 0 -> 170 | 3 | two, both in the same turn |
| `GeometryReader` resized by the writes | appears, body (17), reader content with height 37, reader `onChange` 20 -> 37, root `onChange` 0 -> 17 | 2 and the reader | child before parent |
| Button shows 10 rows that write | action, body, `onChange` shows, appears 9 to 0, body, `onChange` count 0 -> 10 | 2 after the click | one further update, same turn |
| `withAnimation` in odd rows of 6 | appears, then 6 bodies (1 to 6): the actions of one update group by transaction across actions, a run of equal transactions is one group | 6 | only 0 -> 1 and 1 -> 2 |
| `withAnimation` in rows 3 to 5 (they appear first) | appears, body (3), body (6) | 2 | 0 -> 3, 3 -> 6 |
| One action alternating six writes | same as the odd rows: 6 bodies | 6 | only 0 -> 1 and 1 -> 2 |
| Chain of 30 (each `onAppear` shows the next row) | appear, body, appear, body, ... 30 times | 31 | only 0 -> 1 and 1 -> 2 |
| Chain of 200, and 20 levels of 5 rows | all in one turn; SwiftUI never deferred to the next frame | 201 / 21 | only the first two |

So the actions of one update behave as one action: their writes fold into the next update, transactions group across actions as round 44 found within one action, and a chain of updates runs to completion in one frame. A given `onChange` fires at most twice per frame (SwiftUI's "tried to update multiple times per frame"); round 44's "once per group" holds for up to two groups.

## The engine today

Every lifecycle action reaches `ProgramModel.performUnattended`, which starts a batch with `Task.immediate` inside the callback; the batch renders and publishes before the callback returns, so 17 `onAppear` actions are 17 batches. SwiftUI coalesces the 17 publishes into one update, so the number of SwiftUI updates already equals the compiled build's in every case below except chains; the extra cost is the renders, and the printed difference is in `onChange`, whose old value comes from the engine's latest render, not from the previous SwiftUI update.

Per case (the step after the click, or the first frame for `appear-first` and each scroll step for `scroll`): batches, root renders, SwiftUI updates, rests, step time and longest stall in ms (`paperplane time`), and whether the printed output equals the `swiftc` build of the same source. `marker` is the fold prototype described below.

| Program | Mode | Batches | Renders | Updates | Rests | ms | Same output |
|---|---|---|---|---|---|---|---|
| `appear-first` | today / marker | 18 / 2 | 18 / 2 | 2 / 2 | 0 / 0 | 5.7 / 4.4 (first frame) | no / yes |
| `appear-state` | today / marker | 20 / 3 | 20 / 3 | 2 / 2 | 0 / 0 | 11.6, 8.7 / 10.8, 7.6 | no / yes |
| `appear-observable` | today / marker | 19 / 3 | 19 / 3 | 2 / 2 | 1 / 0 | 14.7, 9.4 / 10.9, 7.7 | no / yes |
| `appear-task` | today / marker | 12 to 21 / 3 | same as batches / 3 | 3 / 2 | 1 / 1 | 15.1, 10.1 / 15.2, 9.9 | no / yes |
| `change-writes` | today / marker | 20 / 4 | 20 / 4 | 3 / 3 | 1 / 0 | 14.4, 9.8 / 12.0, 8.7 | no / yes |
| `geometry` | today / marker | 20 / 4 | 20 / 4 | 3 / 3 | 1 / 0 | 14.5, 9.6 / 12.6, 7.1 | no / no |
| `anim-alternate` | today / marker | 9 / 3 | 9 / 8 | 7 / 7 | 0 / 1 | 9.3, 6.3 / 14.2, 9.2 | no / yes |
| `anim-block` | today / marker | 9 / 3 | 9 / 4 | 3 / 3 | 0 / 0 | 9.0, 5.8 / 10.5, 5.7 | no / yes |
| `anim-one-action` | today / marker | 3 / 2 | 8 / 7 | 6 / 6 | 0 / 0 | 7.1, 3.7 / 8.8, 5.0 | yes / yes |
| `chain` | today / marker | 39 / 31 | 39 / 31 | 31 / 31 | 3 / 4 | 40.1, 9.9 / 47.1, 10.2 | no / no |
| `scroll`, per step | today / marker | 22 / 2 | 22 / 2 | 1 / 1 | 0 / 0 | 12.6, 10.0 / 9.4, 6.8 | no / no |

What differs today, each line of output:

- `onChange` after several actions prints the value of the engine's previous render as the old value: `onChange count 16->17` where `swiftc` prints `0->17`; `appeared 19->20` where it prints `10->20`.
- When a batch rests part way through an update (`appear-task`), SwiftUI updates in between with a tree that has only some of the writes: `onChange count` fires twice (`7->8`, `8->17`) where `swiftc` fires once, and that intermediate tree is drawn.
- Animated writes from several actions: `onChange count 5->6` twice where `swiftc` prints `0->1`, `1->2`.
- Chains: each link is a batch and a publish, rests split the chain across turns, so SwiftUI's two-per-frame limit restarts and `onChange level` fires 8 more times in 30 links.
- `geometry`: the reader's `onChange(of: proxy.size.height)` did not print in these `paperplane time` runs, also without any `onAppear` (`engine/geometry-resize.swift`). Round 51 found this was the measurement, not the engine: `paperplane show` prints `reader onChange 20.0->37.0`, and `Conformance/Interactive/geometry-reader-resized-by-a-press-fires-on-change.swift` matches the `swiftc` build's `reader height 20.0 37.0` and `reader width 200.0 217.0` after each press; `paperplane time` closed the window before SwiftUI's next update ran the reader's `onChange`.
- `scroll`: lazy rows appear in no fixed order in either build, and `paperplane time` closing the window runs `onDisappear` for the visible rows; apart from those, folding makes the `onChange` values equal.

None of these programs is in the conformance suite; the suite compares output and frames, and its `onAppear` programs (`on-appear-in-rows`, `on-appear-loads-initial-data`, `on-appear-and-on-disappear-under-an-if`, the lazy rows programs) print nothing that depends on how many renders an update took.

## Folding prototypes

All in `prototype.diff`. Each collects lifecycle actions (`onAppear`, `onDisappear` and dismiss actions through `performUnattended`, change observers through `performObserver`, `.task` starts through `runTask`) in delivery order and runs them as one batch at a hook.

| Hook | Result |
|---|---|
| `DispatchQueue.main.async` (`async`) | one batch per update, but on the next turn: SwiftUI draws a frame without the writes first, and the far jump program took 3 updates spread over 3 turns |
| `RunLoop.main.perform` and `CFRunLoopWakeUp` (`perform`) | same as `async` |
| A `@State` token on `ProgramView` and `onChange(of:)` (`token`) | one batch per update in the same turn, but `onChange` fires only twice a frame, so the third flush in a frame never ran and the program hung waiting |
| A 1 x 1 view in an overlay that observes an `@Observable` serial, with `.onAppear` before `.id(serial)` (`marker`) | one batch per update in the same turn, one extra SwiftUI pass per flush that re-evaluates only the marker, output equal to `swiftc` in 8 of the 11 programs |

The marker hook changes SwiftUI's own behaviour in one measured pattern. `engine/self-feeding.swift` (the program of the `selfFeedingCallbacksProgram` test with prints) flips `if flips { a } else { b }` from both branches' `onAppear`. The `swiftc` build prints `b appears`, `a appears` once each and stops: SwiftUI does not run `onAppear` again for a view removed and inserted again within one frame. The engine today does the same. With the marker hook the engine flipped 1,204 times a second at 85% CPU, still responsive because batches rest. `compiled.swift selffeed first deferred` postpones each write by one pass with the same marker in a compiled program, and that build never returns from its first frame. So any hook that runs the actions one SwiftUI pass after their callbacks changes which `onAppear` actions SwiftUI runs.

## Lazy rows that write state in `onAppear`

`lazy-rows-state-cache-boundary.swift`, 25 steps of 600 points; leases alive after the last step, median step time and longest stall in ms over the 25 steps (two runs each, equal within 0.3 ms):

| Engine | Batches, renders, publishes per step | Leases | Step | Stall |
|---|---|---|---|---|
| Today | 7, 7, 7 | 167 | 17.7 | 15.3 |
| Marker fold | 1, 1, 1 | 167 | 12.7 | 10.2 |
| `async` or `perform` fold | 1, 1, 1 | 167 | 13.1 | 7.1 |
| Stable lazy rows closure (`PAPER_PLANE_BOXED=1`) | 7, 7, 7 | 347 | 21.9 | 16.7 |
| Marker fold and stable closure | 1, 1, 1 | 347 | 12.9 | 10.1 |
| No publish after the first frame (`PAPER_PLANE_NOPUBLISH=1`, `cache-empty-on-appear.swift`) | 7, 7, 0 | 347 | | |
| Empty `onAppear` (`cache-empty-on-appear.swift`) | 7, 7, 1 | 167 | 17.2 | 14.9 |
| No `onAppear` (`cache-no-on-appear.swift`) | 0 | 347 | 10.6 | 7.9 |
| No `onAppear`, a button pressed after each step (`cache-no-on-appear-with-tick.swift`) | 1 per press | 187 | | |

The compiled build of the same program kept 347 rows at step 17 and 354 from step 18 on (`compiled cache`), with 20 rows realized, 7 placed and one root `body` per step, as the engine.

So the shorter cache is not caused by the number of batches: one batch and one publish per step still keeps 167. It is caused by publishing a tree that changes what `LazyRowsView`'s `ForEach` content closure captures: the dictionary of rows built by the batch and the render context, both new on every publish. SwiftUI compares a `ForEach`'s data and the values its content closure captures, and treats a difference as a data change, which shortens how long a lazy stack keeps offscreen rows. The compiled probe shows the same rule: a `ForEach` whose data value changes on every update keeps 174 rows (`custom`, `custom nostorage`), one whose closure captures an `Int` that changes keeps 174 (`twocaptures`), and the same with unchanged values keeps 354 (`custom sametag`, `twocaptures samecapture`, `boxedcapture`). Writing rows through a conditional (`conditionalrow`) kept every row it realized, 507 after 25 steps, so the "about 20 layout passes" in `lazy-rows/LazyRows.md` holds only for the plain structure.

Round 51's fix pass asked what sits between the lazy stack and the `ForEach` in the bridge's other shapes, with `compiled cache <option> steps=17`, leases alive after 17 steps (the base program keeps 347). A view holding an `Int` that changes every update and returning a `ForEach` whose closure captures only unchanged values keeps 347 placed directly in the lazy stack (`directinner`) or behind a plain view that passes the `Int` on (`directslot`), and 174 behind a `switch` (`directswitch`, `wrap=inner`, which also sits behind the program's own `if`), behind an `Equatable` view that compares the `Int` (`wrap=slot`, `wrap=slotany` with `AnyView`), behind a `switch` of such slots (`wrap=slots`, the shape of `SlotChildren`), or inside an index `ForEach` whose closure captures the changing array (`wrap=indexed`, the shape of `ChildViews`; 347 when the array stays the same, `wrap=indexedstable`). With a `@StateObject` store and `_UnaryViewAdaptor` rows, as `LazyRowsView` draws them, 174 and 167 (`wrap=innerstore`, `innerstoreunary`, `slotstore`). The same view behind the `switch` keeps 347 when it runs again because it reads the changed value through observation (`directswitchreads`) or when it is `Equatable` and compares equal (`directswitcheq`); behind the index `ForEach` an equal `Equatable` child does not help (`indexedeq`, 174). `AnyView` around the whole lazy stack changes nothing (`anystack`, 347). So the engine now keeps leased rows out of the tree SwiftUI compares and hands them to `LazyRowsView` through observation. Ten views before the lazy `ForEach` keep 288 (`tensiblings`).

`PAPER_PLANE_BOXED=1` passes the built rows and the render context through a `@StateObject` box the closure captures, so the closure is equal across publishes. In the prototype the row slots then no longer see rows the batch rebuilt (20 slot bodies a step instead of 40), which is harmless in this program, whose rows never change after they appear, but wrong in general; a real version must hand each slot its row through something the slot observes.

## iOS

`run-ios.sh` ran `appear`, `appear first`, `observable`, `task`, `changewrites`, `geometry`, `anim rows=6`, `anim block rows=6`, `anim oneaction rows=6`, `chain levels=30` and `chain levels=200` on the iPhone 17 simulator, iOS 27.2: every order, count, value and turn matched macOS, including the reverse `onAppear` order, the synchronous `.task` start, the two-per-frame `onChange` limit and the chain of 200 in one turn.
