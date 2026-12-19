# List rows experiment

Standalone programs that measure what compiled SwiftUI does with a `ForEach` in `List` and `Form` when each row is drawn the way a lazy bridge would draw it, on macOS 27.2 and the iOS 27.2 simulator (iPhone 17), so round 53 can build list rows on demand. Nothing here is part of the engine or the test suite.

```sh
swiftc -O -parse-as-library -swift-version 5 -target arm64-apple-macosx26.0 rows.swift -o rows
./rows <layout> <wrap> <rows> [cost | visible | long steps=n by=points [capture | capture=<kind>]] [mod=onchange] out=<dir>
./rows compare a.png b.png
Benchmarks/experiments/list-rows/run-ios.sh <layout> <wrap> <rows> [options]
LIST_ROWS_BATCH=<file of argument lines> LIST_ROWS_SHOTS=<dir> Benchmarks/experiments/list-rows/run-ios.sh plain
.build/release/paperplane bench Benchmarks/experiments/list-rows/engine-list-simple-rows.swift
```

Layouts: `plain` (`List { ForEach }`), `section` (with header and footer), `form` (`Form { Section }`), `statics` (static rows before and after), `decorated` (`listRowBackground`, `listRowInsets`, `listRowSeparator`, `listRowSeparatorTint`), `badges`, `swipe` (`swipeActions`), `selection` (`List(selection:)` with an explicit `.tag` that differs from the id), `implicit` (the same with the `ForEach` id as the tag), `links` (`NavigationLink(value:)` rows in a `NavigationStack`), `delete` (`onDelete`, and edit mode on iOS), `menu` (`contextMenu`), `buttons`, `controls` (a `Form` of `Toggle`, `Picker`, `LabeledContent`), `disclosure` (`DisclosureGroup` rows), `lazy` (a `LazyVStack` in a `ScrollView`, for the capture kinds). `visible` publishes three times after the first frame and reports what each publish did to the rows on screen.

Wraps, each row's root as the `ForEach` content returns it:

- `plain`: the compiled row, a concrete custom view (`RowBody`, with `@State` and a `@StateObject` lease).
- `adaptor`: the round 50 lazy row, `_UnaryViewAdaptor(Slot)`, the slot holding the lease and drawing `if row { SizeRecorder { AnyView(row) } } else { placeholder }`. `late` delivers each row one run-loop turn after the slot asks, with the bridge's placeholder (1,000 points before any row was measured).
- `boxed`: the slot's body is the size-recording `Layout` with the `if` inside it, so the slot is one view by its type without the adaptor. `boxedlate` delivers late; `boxedhoist` applies the list traits outside the slot, in the `ForEach` closure; `selfhoist` applies them on the slot's own root, from values known once the row is built (`selfhoistlate` late).
- `unary` (slot body typed `AnyView`), `anyslot` (`AnyView(Slot)`), `slotonly` (the slot with no adaptor), `bare` (`_UnaryViewAdaptor` around the compiled row), `anyrow` (`AnyView` of the compiled row), `hstack`, `outerhstack`, `padded`, `recorder`: controls.

Each phase prints the rows whose `body` ran, slot bodies, leases made and released, rows whose `@State` came back fresh, and the table's or collection view's rows, row frames and (macOS) trailing row actions. Screenshots come from `cacheDisplay` on macOS, as `ViewSnapshot` takes them, and `drawHierarchy` on iOS.

All numbers: M1 Pro, Swift 6.4.2, load average below 4 for timings (the simulator's boot reached 150; semantics only ran then).

## Which rows SwiftUI builds

| | macOS `List` | iOS `List`, `Form` |
|---|---|---|
| Compiled rows, first frame, 1,000 / 10,000 rows | the 22 visible rows; the content closure runs for 0 to 199 and the last 101 | the 13 visible rows |
| Compiled rows with `onChange` in the row | 301 bodies (0 to 199 and the last 101), and the action runs in all 301 on a change | not measured |
| A row whose type may be several views (`if`, `switch`, a body typed `AnyView`) and contains `onChange`, `task` or `preference` | every row's body, 1,000 of 1,000 | not measured |
| `adaptor`, `boxed` | 22 slot bodies | 13 slot bodies |
| `unary`, `anyslot`, `slotonly` | 1,000 slot bodies at the first frame | 1,000 (`anyslot`) |
| `selfhoist` (list traits on the slot root) | 301 slot bodies; `scrollTo` the last of 10,000 rows made 10,021 slots and took 4.6 s against 0.23 s compiled; 100,000 did not finish in 200 s | 16 slot bodies (compiled: 15 rows) |

Other row modifiers (second fix pass, `mod=<name>`, 1,000 rows, the shared tick changed once): `onReceive` of a publisher sent on each tick behaves like `onChange`, its action running in rows 0 to 199 and 899 to 999 (301 rows); `task(id:)` of the tick restarted only in the 22 visible rows; `task`, `onAppear` and `onDisappear` ran nothing on the tick, and every variant built the 22 visible rows' bodies at the first frame. The engine accepts `onReceive` only on the outermost view of `ContentView`'s body with a `Timer.publish` property, so it never reaches a row.

The `onChange` row is why `Benchmarks/experiments/lazy-rows` recorded 301 rows for macOS `List`: its row carried `onChange`. Plain rows build only what is visible.

## How long a row keeps its state

Leases of row roots kept (state alive) after 120 scroll steps of 500 points over 10,000 rows, with a publish each step; `capture` makes the `ForEach` closure capture a value that changes on each publish.

| Wrap | macOS | macOS, capture | iOS | iOS, capture |
|---|---|---|---|---|
| `plain` (compiled) | 99 | 1,598 (every row visited) | 53 | 43 |
| `boxed` | 99 | 1,598 | 53 | 43 |
| `adaptor` | 22 | 22 | 28 | 33 |

What counts as a changing capture (round 53 fix pass, `plain` layout and wrap, macOS, 120 steps of 500 points over 10,000 rows, a publish each step, `capture=<kind>`): nothing captured 99 rows kept; `int`, an `Int` body local that changes each publish, 1,598; `same`, a body local that keeps its value, 99; `string`, an equal 40-character `String` made again each body (new storage), 99; `array`, an equal `[Int]` made again each body, 99; `self`, the closure reading a stored `let` of its view that changes each publish, so it captures `self`, 1,598; `selfsame`, the same with the `let` unchanged, 99. So SwiftUI compares the captured values by value, field by field through a captured `self`, not by storage identity.

### Round 54: the comparison, kind by kind

`capture=<kind>` with `long steps=120 by=500` over 10,000 rows, a publish each step, leases kept at the end. `plain` is the macOS `List`; `lazy` (layout) is a `LazyVStack(spacing: 0)` in a `ScrollView`, macOS. "Changing" kinds change on every publish; the closure's output (`RowBody`) never changes. `state` and `binding` run the `ForEach` in a view that owns the `@State` or takes the `@Binding`, written from `onChange(of: counter)`.

| Kind | Captured | `List` | Lazy stack |
|---|---|---|---|
| `none` | nothing | 99 | 318 |
| `int`, `double`, `bool`, `date` | a changing `Int`, `Double`, `Bool`, `Date` | 1,598 | 168 |
| `same`, `doublesame`, `datesame` | the same values each body | 99 | 318 |
| `nan` | `Double.nan` each body | 99 | 318 |
| `negzero` | `0.0` and `-0.0` in turn | 1,598 | 168 |
| `optional`, `optionalsame` | a changing / unchanged `Int?` | 1,598 / 99 | 168 / 318 |
| `enum`, `enumsame`, `plainenum` | `.first(counter)`, `.first(4)`, a payload-free case in turn | 1,598 / 99 / 1,598 | 168 / 318 / 168 |
| `struct`, `structsame`, `structlabel` | a non-`Equatable` struct with a `String`: changing `Int`; equal fields with a new 40-character string; a string of changing length | 1,598 / 99 / 1,598 | 168 / 318 / 168 |
| `nested`, `nestedchange` | a struct holding a struct holding `[Int]`, equal in new storage / changing | 99 / 1,598 | 318 / 168 |
| `arraychange`, `stringchange` | `[counter]`, `"\(counter)"` | 1,598 | 168 |
| `self`, `selfsame`, `selfother` | `self` read through a stored `let` that changes / does not / a different stored `let` changes | 1,598 / 99 / 1,598 | 168 / 318 / 168 |
| `state`, `statesame` | `self` with a `@State` the rows read, changed / not | 1,598 / 99 | 168 / 318 |
| `binding`, `bindingsame` | `self` with a `@Binding` the rows read, changed / not | 1,598 / 99 | 168 / 318 |
| `bindingarray`, `bindingarraysame` | `[$value]` built each body in the view that takes the `@Binding`, its value changed / not (round 54 fix pass) | 1,598 / 99 | not run |
| `object`, `objectnew` | an `@Observable` object whose property changes / a new object each body | 99 / 1,598 | 318 / 168 |
| `closure`, `closurethin` | a new closure capturing a constant / capturing nothing | 99 | 318 |
| `closurechange`, `closureswap` | a closure capturing a changing value / two closure literals in turn | 1,598 | not run |
| `alwayseqpod`, `nevereqpod` | a plain-data struct whose `==` always says true / false, its field changing / not | 1,598 / 99 | 168 / 318 |
| `alwayseqtext`, `nevereqtext` | the same with a `String` field | 99 / 1,598 | 318 / 168 |
| `fieldeqtext` | a non-`Equatable` struct holding an `alwayseqtext` value whose field changes | 99 | not run |
| `eqstructnan`, `structnan` | an `Equatable` / non-`Equatable` struct of a NaN and a 40-character string | 1,598 / 99 | not run |
| `optionalnan`, `optionaleqnan` | `Double?` NaN / an `Equatable` struct with NaN, optional | 99 / 1,598 | not run |
| `arraystring`, `arraystringsmall` | `[String]` built each body, 40 and 3 characters | 99 | not run |
| `arraypayload`, `arrayobject` | `[Payload]` (non-`Equatable`, a 40-character string) built each body; `[Handle()]` | 1,598 | not run |
| `arraynoneq`, `arraynan`, `arrayeqnan` | constant literals: `[Opaque(1), Opaque(2)]`, `[Double.nan]`, `[Mixed2(.nan, "x")]` | 99 | not run |
| `arraynoneqchange` | `[Opaque(counter), Opaque(2)]` | 1,598 | not run |
| `setorder` | an equal `Set<String>` written in two orders | 99 | not run |
| `dictionarysame`, `dictionarychange` | an equal / changing `[String: Int]` | 99 / 1,598 | not run |
| `color`, `colorsame` | `Color.red` and `.blue` in turn / `.red` each body | 1,598 / 99 | not run |
| `once` | a value that changes at step 10 and stays | 99 | 318 |

So SwiftUI compares each captured value against the previous update's (`once`), as follows: a plain-data value (no references: numbers, `Bool`, `Date`, payload-free enums and structs, enums and optionals of them) bit for bit, whatever its `==` says (`nan`, `negzero`, `alwayseqpod`, `nevereqpod`); an `Equatable` value that holds references with its `==` (`alwayseqtext`, `nevereqtext`, `eqstructnan`, `optionaleqnan`, nested in `fieldeqtext`), which for `String`, `Array`, `Set` and `Dictionary` is value equality after a storage check; any other value field by field (`structsame`, `structnan`), objects by identity, closures by function and captured values, and an `@State` or `@Binding` by the value it holds. An array of non-`Equatable` elements counts as changed when it has new storage (`arraypayload`, `arrayobject`); a constant array literal keeps its storage across bodies, which is why `arraynoneq`, `arraynan` and `arrayeqnan` count as unchanged. The lazy stack agreed with the `List` on every kind it ran.

On the iOS 27.2 simulator (`run-ios.sh`, same arguments) the `List` kept 53 rows for `none`, `same`, `statesame`, `structsame`, `nan`, `object`, `alwayseqtext` and `once`, and 43 for `int`, `self`, `selfother`, `state`, `binding`, `stringchange`, `negzero`, `objectnew`, `closurechange` and `nevereqtext`; the lazy stack 293 against 162 for the same split (`statesame` 235 and `state` 147, whose owner view adds an `onChange`). So iOS follows the same comparison.

`visible` (1,000 rows, three publishes after the first frame): with `none`, `int` or `state`, on macOS (`List` and lazy stack) and iOS (`List`), a publish ran no row `body` and no `onAppear`. A changed capture changes only how long offscreen rows keep their state.

The compiled build is not deterministic everywhere: `Conformance/Interactive/list-rows-state-cache-boundary-with-a-changing-capture.swift` with 60 steps back up ended at 283, 296, 295 and 242 rows kept in four `swiftc` runs (the engine 234 to 236), while every frame through the first 8 steps back matched across runs, so the comparison stops 6 steps back. A 200-point `List` whose capture never changes dropped rows at its edge in some `swiftc` runs and not in others 3 steps back, so the programs that check a capture changing only on a press and an equal string in new storage are lazy stacks.

Over the short phases (scroll 1,000 points and back, inserts, a move, a removal, `scrollTo` 500 and back) `boxed` released leases on exactly the rows and phases the compiled rows did on iOS (for example `[1,17-27,30]` after the jump) and kept every visited row on macOS, as the compiled rows did. `adaptor` and `bare` released each row a few rows after it scrolled out, on both platforms, and the row came back with fresh state, which the compiled rows never did: in a `List`, `_UnaryViewAdaptor` makes SwiftUI drop a row's state when the table or collection view reuses its cell.

State below the row's root is per cell in compiled SwiftUI: with `HStack { RowBody() }` as the row, `RowBody`'s `@State` and lease were released when the row scrolled out and came back fresh, on both platforms, while a custom view at the root (`outerhstack`) kept its own `@State`, and a modifier chain (`RowBody().padding()`) kept `RowBody`'s. In `boxed`, likewise, the slot kept its lease and the content inside the `Layout` came back with fresh SwiftUI state.

## Traits read from inside the row

Screenshots of `boxed` compared with `plain`, pixel for pixel, first frame, after scrolling and after edits:

| Feature | macOS | iOS |
|---|---|---|
| Plain rows, `Section` header and footer, static rows around, `Form` | identical | identical |
| `NavigationLink(value:)` rows (chevrons) | identical | identical |
| `Button` rows, `Toggle` / `Picker` / `LabeledContent` in a `Form` | identical | identical |
| `badge` | identical | identical |
| `swipeActions` | identical, 1 trailing action per row in `boxed`, `adaptor` and `boxedlate` | screenshots identical; the action is not observable from outside (accessibility showed 0 for compiled rows too) |
| `onDelete` | 1 trailing delete action per row | edit mode draws the delete controls identically |
| `listRowBackground`, `listRowInsets`, `listRowSeparator`, `listRowSeparatorTint` inside the row | lost (816,000 pixels differ); identical when applied outside the slot or on the slot's root, also when the row arrives a turn late | lost (2.6 million pixels differ); identical on the slot's root, also late |
| `.tag` inside the row, for `List(selection:)` | lost: no highlight; a tag outside the slot works | lost; outside works |
| Implicit tags from the `ForEach` id | work, but only because the probe's id is the selection's type | same |
| `DisclosureGroup` rows | differ: in a compiled `List` its content becomes outline rows | differ |

A compiled quirk found on the way: a `.badge` anywhere in the row's chain, even `.badge(0)`, made macOS drop `listRowBackground` and `listRowInsets` for that row.

## Placeholders

On macOS the table keeps the heights it measured. With the bridge's 1,000-point placeholder for rows delivered a turn late, the table's content height started at 71,641 points against 25,043 compiled and was still 48,187 after a jump. When the first measured row sized the placeholders (`selfhoistlate`), the content stayed within 0.5% of compiled (25,191 against 25,095 points).

## Cost

Main-thread CPU, ms: first frame / counter update (median of 12) / insert at 0 (median of 8) / `scrollTo` the last row. macOS medians of three runs, load average 1.5 to 2.5; iOS simulator single runs, indicative only.

| | 1,000 rows | 10,000 rows | 100,000 rows |
|---|---|---|---|
| macOS `List`, compiled rows | 61 / 3.6 / 16 / 48 | 63 / 3.3 / 19 / 158 | 69 / 3.7 / 38 / 2,025 |
| macOS `List`, `boxed` | 62 / 3.2 / 17 / 37 | 63 / 3.7 / 19 / 145 | 66 / 6.7 / 31 / 1,852 |
| iOS `List`, compiled rows | 162 / 1.0 / 19 / 69 | 177 / 2.5 / 19 / 241 | 174 / 2.9 / 37 / 1,926 |
| iOS `List`, `boxed` | 164 / 2.0 / 9 / 59 | 186 / 2.5 / 23 / 243 | 161 / 5.8 / 29 / 1,921 |
| iOS `Form`, compiled rows (200 / 1,000 / 10,000) | 176 / 1.2 / 22 / 64 (200); 177 / 1.1 / 14 / 65 (1,000) | 170 / 2.5 / 22 / 242 | – |

First frames, updates and inserts barely grow with N on either platform; a jump to the end grows with N in compiled SwiftUI itself, 2 s at 100,000 rows. iOS `Form` does not grow with its rows, unlike macOS `Form`, whose first layout grows with the square of its rows.

The engine today (`engine-list-simple-rows.swift`, release `paperplane bench`, view build / rebuild / first frame / press to frame, ms): 250 rows 0.39 / 0.33 / 14.8 / 9.5; 1,000 rows 1.54 / 1.27 / 16.3 / 12.9; 4,000 rows 5.67 / 4.99 / 19.9 / 21.4; 6,000 and 20,000 rows stop at the 20,000-node limit.
