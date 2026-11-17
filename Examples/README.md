# Examples

Ten small apps, one file each, that rebuild the minimum recognizable screen of a well-known open-source SwiftUI app or Apple sample. Each was written first the way a model would write it for `swiftc` on macOS, kept in `first-drafts/`, then adapted until the engine runs it. All code and data are original; nothing is copied from the apps they resemble.

Run one with the engine:

```sh
swift build -c release
.build/release/dui render Examples/timeline.swift timeline.png --live
.build/release/dui check Examples/weather.swift --allow-host api.open-meteo.com
```

A host shows an app with `ProgramSession` and `ProgramView`; the three apps that fetch need their host granted through `NetworkPolicy(allowedHosts:)`, which `dui run` and `dui check` take as `--allow-host`. Without the grant each shows its own error state, which `Tests/EngineTests/ExamplesTests.swift` checks, and `screenshots/*-host-not-allowed.png` shows.

## Apps

| File | Resembles | Allowed hosts | Main flow |
|---|---|---|---|
| `timeline.swift` | A Mastodon client's home timeline, as in Ice Cubes | none | Boost and favorite posts, open a thread, compose in a sheet |
| `hacker-news.swift` | A Hacker News reader | `hn.algolia.com` | Front page fetched as JSON, story detail with comments, reload, loading and error states |
| `feed-reader.swift` | NetNewsWire | none | Three-column split view: smart feeds and feeds, articles, the article pane; reading marks an article read, starring |
| `landmarks.swift` | Apple's Landmarks sample | none | List with a favorites filter, detail with a favorite button, a featured tab of categories |
| `scrums.swift` | Apple's Scrumdinger sample | none | Meeting cards, detail, edit sheet, a meeting timer built on `.task(id:)` and `Task.sleep` |
| `food-truck.swift` | Apple's Food Truck sample | none | Dashboard with stat cards and two Swift Charts, week and month, an orders tab with detail |
| `weather.swift` | A weather app | `api.open-meteo.com` | Current conditions, a 24-hour row, a ten-day list, °C and °F |
| `reminders.swift` | A reminders app | none | Lists in a sidebar, complete, add, delete and move reminders, a due date with `DatePicker` in a sheet |
| `repo-browser.swift` | A GitHub repository browser | `api.github.com` | Search field, results from JSON, detail with stats |
| `expenses.swift` | An expense tracker | none | Summary with totals grouped by `Dictionary(grouping:)` and a chart, an add form, a settings tab |

Screenshots of each first screen are in `screenshots/`, drawn by `dui render --live`; `reminders`, a split view with no frame of its own, is drawn with `--size 760x520`. `screenshots/ios/` holds each app's first frame in the iOS simulator on an iPhone 17, drawn by `Scripts/test-ios.sh`: all ten validate with `dui check --platform ios` and draw with no failure, but the apps were written for a Mac window, so those with `.frame(minWidth: 520)` or wider, such as `expenses`, `food-truck`, `scrums` and `timeline`, and `feed-reader`'s fixed split view columns, lay out wider than the phone and are cut at the left edge, and the three fetching apps show their error state, because `DUIHost` grants no network. The three fetching apps are drawn from the literal-JSON copies the conformance harness uses, because tests never reach the network.

## Under the harness

`Conformance/Interactive/example-*.swift` plays each app's main flow against a `swiftc` build, except the two split-view apps, and `Conformance/Rendered/Apps/Examples/` compares the first screen of `timeline`, `food-truck` and `expenses` pixel for pixel. The fetching apps' copies read the same JSON from a string literal so both builds agree. `feed-reader` and `reminders` use `NavigationSplitView`, which the engine draws with its own layout, so they are checked only by the engine test that every example validates, renders and leaves nothing allocated. `landmarks` and `scrums` are compared only interactively: their static snapshots differed from `swiftc` by a few pixels in a checkbox and in the `person.3` symbol.

## From first draft to final

| App | First-draft diagnostics (`dui check`) | Fixed in the engine this round | Adapted in the app | Still impossible |
|---|---|---|---|---|
| timeline | `@Observable` class; `CGFloat`; `TextEditor` | — | State as structs in `@State` with closures; `Double` for sizes; `TextField` for compose; fixed post ages instead of `Text(date, style: .relative)`; the compose button moved out of the toolbar and the thread link into the row so the harness can click them | `TextEditor` before round 13 |
| hacker-news | `URL.host()`; generic `LoadState<Value>` enum; `@Observable` class; `Link` | `if let (data, _) = try? await` (not used in the end), `.refreshable` stays rejected | Algolia's one-request API instead of one request per item, which the 60 per minute limit would refuse; `URL.host` property; separate state fields; reload as a button; static fetch functions as top-level `@MainActor` functions; a `ScrollView` instead of `List` so rows can be clicked by the harness | `@Observable`, generic types, `Link`, `.refreshable` |
| feed-reader | `@Observable` class; `textSelection` | — | State as a struct; `switch` over an unwrapped optional; fixed relative dates instead of the clock | `@Observable`, `textSelection`, `isDateInToday` in a compared program |
| landmarks | `@Observable` class; `CGFloat`; `@Environment(ModelData.self)`; `var` in a view builder (`@Bindable`); `NavigationLink` in a split-view column; `.environment(_:)` | — | `@State` array passed down as a `@Binding`; `NavigationStack` with links instead of a split view; `Tab` builder | `@Observable` with `@Environment` and `@Bindable` |
| scrums | custom `LabelStyle`; `Section(header: Text)`; `listRowBackground`; `Button(_:systemImage:)` | `Button(_:systemImage:action:)` | `Section("…")`; card backgrounds instead of `listRowBackground`; `Stepper` instead of `Slider` with a computed binding; edit sheet without a toolbar | custom styles, `listRowBackground`, `Slider` with `step:` |
| food-truck | `@Observable` class; `.background.secondary`; `formStyle(.grouped)` | — | `tint.opacity(0.1)` backgrounds; plain `Form`; tuples replaced with a `DonutTotal` struct; week and month buttons added | `@Observable`, `.grouped` form style (safety list), `annotation` on marks was not tried |
| weather | `@Observable` class | `defer` stays rejected with an alternative | State in the view; `fetchForecast()` as a top-level `@MainActor` function; snake-case property names, because `convertFromSnakeCase` turns `temperature_2m` into `temperature2M` (Foundation does this in `swiftc` too); `.fixedSize()` on the hour labels | `@Observable`, `defer` |
| reminders | `lineLimit(2...4)`; `Array.indices`; `Button(_:systemImage:)` | `Button(_:systemImage:action:)` | Title shown as `Text` instead of an inline `TextField`; quick-add field; a sheet without a toolbar | `lineLimit` ranges (safety list) |
| repo-browser | `@Observable` class; `switch` over `String?`; `AsyncImage`; `.quaternary` as a value; `Link` | `.number.notation(.compactName)` | Initials in a circle instead of avatars; `Color.secondary.opacity`; search button and field instead of `.searchable` with `onSubmit(of:)` | `AsyncImage`, `Link` |
| expenses | `@Observable` class; computed currency code; `@Bindable`; `@AppStorage` | — | Bindings passed down; `"USD"` literal; `ProgressView` instead of `Gauge`; bars instead of `SectorMark` | `@Observable`, `@AppStorage`, `SectorMark`, a computed currency code |

The first `dui check` of the ten drafts, run before this round's `systemImage` and number-format changes and saved in `first-drafts/check-output.txt`, reported 72 diagnostics, a lower bound because checking stops inside a statement that failed. Every draft was rejected. Eight of the ten keep their state in an `@Observable` class, which no small fix gets past, because the engine has no classes; moving that state into `@State` structs and passing bindings and closures down was the largest adaptation in every one of them.

## After classes (round 13)

A release `dui check` of the ten unchanged first drafts, after classes with `@Observable`, `@Bindable` and `@Environment(Model.self)`, `CGFloat`, `defer` and `TextEditor`, went from 72 diagnostics and no draft accepted to 63 diagnostics and one draft accepted, `timeline`. It still does not run unchanged: its rows put the boost and favorite `Button`s inside a `NavigationLink`'s label, and the engine traps on a button inside a link, so 0 of 10 run as written. What still rejects each draft:

| Draft | Remaining diagnostics |
|---|---|
| timeline | none; traps at run time with a `Button` inside a `NavigationLink` |
| landmarks | a `NavigationLink` in a split view column; `EdgeInsets` |
| weather | `URLComponents` (the other two lines follow from it) |
| reminders | `lineLimit(2...4)`; `Array.indices`; `ContentUnavailableView` |
| feed-reader | `switch` over an optional with a `nil` case; an `inout` closure parameter; `Array.indices`; `textSelection`; `ContentUnavailableView` |
| repo-browser | `URLComponents`; `switch` over `String?`; `AsyncImage`; `.quaternary` as a value; `Link`; `ContentUnavailableView` |
| scrums | a custom `LabelStyle`; `Section(header: Text)`; `listRowBackground` |
| expenses | named tuples from `map`; a computed currency code; `@AppStorage` |
| food-truck | named tuples; a global read in a property's default; `firstIndex(of:)` on a struct holding a `Color`; `.background.secondary`; `.pink` as a contextual member; `formStyle(.grouped)` |
| hacker-news | generic `LoadState<Value>` and a generic method; `URL.host()`; `appendingPathComponent`; `Link` |

The 39 diagnostics about classes, the models' type names, `@Environment(Model.self)`, `@Bindable`, `$store`, `.environment(_:)`, `CGFloat` and `TextEditor` are all gone; the count fell less than that because checking now gets further into each draft and finds what was hidden behind them, such as named tuples and `URLComponents`. The 40-program census accepts 20.

## iPhone (rounds 16 and 17)

`ios/first-drafts/` holds ten iPhone apps written the way a model writes them for `swiftc` on iOS, never edited after; `ios/` holds the versions adapted until the engine runs them. Run one in the simulator, with the existing iPhone 17 on iOS 27.2, which the script boots only if nothing is booted and shuts down afterwards:

```sh
Scripts/run-ios.sh Examples/ios/timeline.swift timeline.png
.build/release/dui check Examples/ios/first-drafts/landmarks.swift --platform ios
```

`Scripts/test-ios.sh compare` builds each program in `Scripts/ios-programs/compared.json` with `swiftc` as a simulator app, drives it and the engine's `DUIHost` through the same steps with `IOSDriver`, and compares their printed output and every screenshot pixel for pixel, allowing 16 pixels of Liquid Glass noise. The apps that fetch run there from their `Conformance/iOS/Apps/` copies, which read the same JSON from a string literal. Screenshots of each app's first screen are in `screenshots/ios/`.

| App | First-draft diagnostics (`dui check --platform ios`: before round 16 → after 16 → after 17) | Fixed in the engine | Adapted in `ios/` | Still impossible |
|---|---|---|---|---|
| timeline | 1 → 0 → 0 | `.medium` detents (16) | nothing; the draft is the app | — |
| landmarks | 2 → 1 → 0 | `EdgeInsets` (16), `$flag.animation()` (17) | nothing since round 17; the draft is the app | — |
| reminders | 5 → 1 → 0 | `ContentUnavailableView`, detents (16), `filter(Calendar.current.isDateInToday)` (17) | nothing since round 17 | — |
| hacker-news | 7 → 1 → 0 | `URLComponents`, `URL.host()` (16), `Link`, `URL.init(string:)` as a function value (17) | nothing since round 17 | — |
| weather | 4 → 1 → 0 | `URLComponents` (16), `toolbarBackground(.hidden, for: .navigationBar)` (17) | nothing since round 17 | — |
| expenses | 17 → 10 → 1 | labeled tuples (16), `@AppStorage`, `.currency(code:)` with a variable, `SectorMark` (17) | `"USD"` literal, `@State` instead of `@AppStorage`, a non-optional amount, bars instead of `SectorMark` | `TextField(value:format:)` bound to a `Double?` |
| food-truck | 11 → 6 → 6 | labeled tuples (16), `SectorMark` (17) | `OrderItem` structs instead of a dictionary of counts in a `Hashable` struct, labeled tuples | unlabeled tuples, a dictionary inside a `Hashable` struct, `.background` and `.pink` as implicit members there |
| scrums | 9 → 9 → 9 | — | `TrailingIconLabel` view instead of a custom `LabelStyle`, `Stepper` instead of a `Slider` through a computed binding | custom `LabelStyle`, computed property setters, `accessibilityLabel` |
| feed-reader | 13 → 12 → 12 | — | `var` with a nested `switch`, `toggleRead` instead of an `inout` closure, no `textSelection` | a `let` assigned once in a `switch`, `inout` closure parameters, `textSelection` (refused on purpose) |
| repo-browser | 13 → 11 → 10 | `.number.notation(.compactName)` (16), `Link` (17) | `String` URLs, initials in a circle instead of `AsyncImage`, the address as text instead of `Link` | `URL` and nested types in `Decodable`, `switch` over `String?`, `AsyncImage`, `.quaternary` as a value |

Drafts passing `dui check --platform ios` unchanged: 1 of 10 before round 16 (82 diagnostics, `ios/first-drafts/check-output.txt`), 1 of 10 after it (52, `check-output-after.txt`), and 5 of 10 after round 17 (38, `check-output-r17.txt`): `timeline`, `landmarks`, `reminders`, `hacker-news` and `weather`. Each count is a lower bound, because checking stops inside a failed statement. `ios/landmarks.swift`, `reminders.swift`, `hacker-news.swift` and `weather.swift` are now the drafts themselves.

All five run unchanged in the simulator. `landmarks`, `reminders` and `timeline` were compared with their `swiftc` builds unchanged and matched pixel for pixel; `timeline` and `reminders` read the clock, so those comparisons matched only because both builds drew within the same second, and their `Conformance/iOS/Apps/` copies with a fixed date are the comparisons that stay deterministic. `hacker-news` and `weather` fetch from the internet, which no test may reach, so their unchanged `swiftc` builds were not run: the engine runs them in `DUIHost`, which grants no network, and shows their error states, and their `Conformance/iOS/Apps/` copies, now the drafts with the JSON read from a literal, are compared. Both differ from `swiftc` only in the glass highlight of the segmented `Picker` in their principal toolbar item.

On macOS, a release `dui check` of the ten Mac first drafts accepts 2 of 10 at the start and at the end of round 17, `timeline` and `weather`, with 43 and then 40 diagnostics (`first-drafts/check-output-r17.txt`); the census accepts 21 of 40 before and after. The Mac `timeline` draft runs with no trap and the Mac `weather` draft shows its error state without a network grant; neither is pixel-compared, because one reads the clock and the other the network.

What the comparison found in round 17: horizontal `BarMark`s with `String` values along y placed their axis labels lower in the engine than in a `swiftc` build on iOS, though they match on macOS, so that spelling is now rejected on iOS and the iPhone apps plot categories along x; vertical bars still differ in the anti-aliasing of their rounded corners on iOS (`chart-bars-styled`, `food-truck`, `expenses`). Text inside a `.medium` detent sheet and over its Liquid Glass backdrop (`timeline`'s compose sheet), a confirmation dialog's button fill, and a segmented `Picker` in a principal toolbar item (`hacker-news`, `weather`) still differ by a few levels; `Docs/Pending.md` lists what was ruled out. In all, 44 of the 53 programs in `Scripts/ios-programs/compared.json` match their `swiftc` builds.

## Timings

Release build on the test Mac, middle of `dui bench`'s runs. `check` is a cold `dui check` process, launch included; compile is parse, resolve and emit.

| App | Lines | Cold `check` | Compile | First view | First frame | Press to frame | Longest stall |
|---|---|---|---|---|---|---|---|
| timeline | 212 | 23 ms | 2.74 ms | 0.11 ms | 12.9 ms | 5.3 ms | 30.9 ms |
| hacker-news (literal) | 212 | 30 ms | 2.63 ms | 0.02 ms | 2.1 ms | — | — |
| feed-reader | 190 | 23 ms | 2.37 ms | 0.09 ms | 32.7 ms | — | — |
| landmarks | 198 | 23 ms | 2.35 ms | 0.15 ms | 17.1 ms | 5.6 ms | 3.5 ms |
| scrums | 257 | 24 ms | 3.69 ms | 0.07 ms | 4.9 ms | 13.5 ms | 8.9 ms |
| food-truck | 241 | 24 ms | 3.12 ms | 0.30 ms | 25.3 ms | 6.5 ms | 4.1 ms |
| weather (literal) | 206 | 25 ms | 2.92 ms | 0.05 ms | 2.5 ms | — | — |
| reminders | 212 | 26 ms | 2.97 ms | 0.22 ms | 28.8 ms | 9.3 ms | 11.9 ms |
| repo-browser (literal) | 201 | 24 ms | 2.98 ms | 0.07 ms | 8.4 ms | 5.7 ms | 35.5 ms |
| expenses | 181 | 26 ms | 2.49 ms | 0.13 ms | 24.7 ms | — | — |

`bench` presses the first button of each screen and measures the first frame before any `.task` runs, so the fetching apps' first frame is their loading state. Over 16 ms: the first frames of the split views, tab views and charts, which is SwiftUI laying out AppKit-backed containers while the engine's part stays under 0.3 ms, and two stalls: timeline's first button opens the compose sheet, whose card and text field lay out in one pass, and repo-browser's first button starts a search whose result rebuilds the list.
