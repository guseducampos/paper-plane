# Examples

Eleven small apps, one file each, that rebuild the minimum recognizable screen of a well-known open-source SwiftUI app, Apple sample, or interactive diagram. Each was written first the way a model would write it for `swiftc` on macOS, kept in `first-drafts/` where adapted, then refined until the engine runs it. All code and data are original; nothing is copied from the apps they resemble.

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
| `hacker-news.swift` | A Hacker News reader | `hacker-news.firebaseio.com` | Top stories fetched one item at a time as JSON, story detail with comments, reload, loading and error states |
| `feed-reader.swift` | NetNewsWire | none | Three-column split view: smart feeds and feeds, articles, the article pane; reading marks an article read through an `inout` closure, starring |
| `landmarks.swift` | Apple's Landmarks sample | none | List with a favorites filter, detail with a favorite button, a featured tab of categories |
| `scrums.swift` | Apple's Scrumdinger sample | none | Meeting cards, detail, edit sheet, a meeting timer built on `.task(id:)` and `Task.sleep` |
| `food-truck.swift` | Apple's Food Truck sample | none | Dashboard with stat cards, a week chart and a top-donuts chart, a searchable orders tab with a detail that advances an order |
| `weather.swift` | A weather app | `api.open-meteo.com` | Current conditions, a 24-hour row, a ten-day list, °C and °F |
| `reminders.swift` | A reminders app | none | Lists in a sidebar, complete, add, delete and move reminders, a new reminder in a sheet with a due date and a priority |
| `repo-browser.swift` | A GitHub repository browser | `api.github.com` | Search field, results from JSON, detail with stats |
| `expenses.swift` | An expense tracker | none | Summary with a budget `Gauge`, totals grouped by `Dictionary(grouping:)` in a `SectorMark` chart, an add form with an optional amount, a settings tab |
| `seven-speed-bike.swift` | An exploded-view 7-speed bike explorer | none | Vector `Canvas` bike with a Compose/Decompose explode slider, tappable subsystem isolation, spinning crank/spokes (`Timer.publish`), braking, hill power model and a 7-gear speed chart |

Screenshots of each first screen are in `screenshots/`, drawn by `dui render --live`; `reminders` and `feed-reader`, split views with no frame of their own, are drawn with `--size 760x520` and `--size 900x560`, and `food-truck` with `--size 760x700`. `screenshots/ios/` holds each app's first frame in the iOS simulator on an iPhone 17, drawn by `Scripts/test-ios.sh`: all ten validate with `dui check --platform ios` and draw with no failure, but the apps were written for a Mac window, so those with `.frame(minWidth: 520)` or wider, such as `expenses`, `food-truck`, `scrums` and `timeline`, and `feed-reader`'s fixed split view columns, lay out wider than the phone and are cut at the left edge, and the three fetching apps show their error state, because `DUIHost` grants no network. The three fetching apps are drawn from the literal-JSON copies the conformance harness uses, because tests never reach the network.

## Under the harness

`Conformance/Interactive/example-*.swift` plays each app's main flow against a `swiftc` build, except the two split-view apps, and `Conformance/Rendered/Apps/Examples/` compares the first screen of `timeline`, `food-truck` and `expenses` pixel for pixel. `food-truck` and `expenses` are their first drafts unchanged, and their interactive copies start on the tab they drive through `TabView(selection:)`, because the drafts' first tabs hold no control, and give `food-truck` a minimum size so its order rows have room. The fetching apps' copies read the same JSON from a string literal so both builds agree. `feed-reader` and `reminders` use `NavigationSplitView`, which the engine draws with its own layout, so they are checked only by the engine test that every example validates, renders and leaves nothing allocated. `scrums` is compared only interactively: its static snapshot differed from `swiftc` by a few pixels in the `person.3` symbol. Since round 22 `landmarks` is its first draft, whose list sits in a split view, so it is checked by the example test and by an engine test that picks a landmark and toggles its favorite; `Conformance/Interactive/example-landmarks.swift` still plays the adapted app against `swiftc`.

## From first draft to final

| App | First-draft diagnostics (`dui check`) | Fixed in the engine this round | Adapted in the app | Still impossible |
|---|---|---|---|---|
| timeline | `@Observable` class; `CGFloat`; `TextEditor` | — | State as structs in `@State` with closures; `Double` for sizes; `TextField` for compose; fixed post ages instead of `Text(date, style: .relative)`; the compose button moved out of the toolbar and the thread link into the row so the harness can click them | `TextEditor` before round 13 |
| hacker-news | `URL.host()`; generic `LoadState<Value>` enum; `@Observable` class; `Link` | `if let (data, _) = try? await` (not used in the end), `.refreshable` stays rejected; since round 24 the draft runs as the example | Algolia's one-request API instead of one request per item, which the 60 per minute limit would refuse; `URL.host` property; separate state fields; reload as a button; static fetch functions as top-level `@MainActor` functions; a `ScrollView` instead of `List` so rows can be clicked by the harness | `@Observable`, generic types, `Link`, `.refreshable` |
| feed-reader | `@Observable` class; `textSelection` | — | State as a struct; `switch` over an unwrapped optional; fixed relative dates instead of the clock | `@Observable`, `textSelection`, `isDateInToday` in a compared program |
| landmarks | `@Observable` class; `CGFloat`; `@Environment(ModelData.self)`; `var` in a view builder (`@Bindable`); `NavigationLink` in a split-view column; `.environment(_:)` | — | `@State` array passed down as a `@Binding`; `NavigationStack` with links instead of a split view; `Tab` builder | `@Observable` with `@Environment` and `@Bindable` |
| scrums | custom `LabelStyle`; `Section(header: Text)`; `listRowBackground`; `Button(_:systemImage:)` | `Button(_:systemImage:action:)`; in round 20 custom label styles, `Slider` with `step:` and bindings through computed setters, so the draft runs as the example | `Section("…")`; card backgrounds instead of `listRowBackground`; `Stepper` instead of `Slider` with a computed binding; edit sheet without a toolbar | none since round 20 |
| food-truck | `@Observable` class; `.background.secondary`; `formStyle(.grouped)` | — | `tint.opacity(0.1)` backgrounds; plain `Form`; tuples replaced with a `DonutTotal` struct; week and month buttons added | `@Observable`, `.grouped` form style (safety list), `annotation` on marks was not tried |
| weather | `@Observable` class | `defer` stays rejected with an alternative | State in the view; `fetchForecast()` as a top-level `@MainActor` function; snake-case property names, because `convertFromSnakeCase` turns `temperature_2m` into `temperature2M` (Foundation does this in `swiftc` too); `.fixedSize()` on the hour labels | `@Observable`, `defer` |
| reminders | `lineLimit(2...4)`; `Array.indices`; `Button(_:systemImage:)` | `Button(_:systemImage:action:)` | Title shown as `Text` instead of an inline `TextField`; quick-add field; a sheet without a toolbar | `lineLimit` ranges (safety list) |
| repo-browser | `@Observable` class; `switch` over `String?`; `AsyncImage`; `.quaternary` as a value; `Link` | `.number.notation(.compactName)`; in round 20 `AsyncImage`, `URL` in `Decodable` and `.quaternary.opacity`, so the draft runs as the example | Initials in a circle instead of avatars; `Color.secondary.opacity`; search button and field instead of `.searchable` with `onSubmit(of:)` | none since round 20 |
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
| food-truck | 11 → 6 → 6 → 0 (19) | labeled tuples (16), `SectorMark` (17), unlabeled tuples from context, dictionaries in `Hashable` structs, `.background.secondary`, `.pink.gradient` (19) | nothing since round 19; the draft is the app | — |
| scrums | 9 → 9 → 9 | — | `TrailingIconLabel` view instead of a custom `LabelStyle`, `Stepper` instead of a `Slider` through a computed binding | custom `LabelStyle`, computed property setters, `accessibilityLabel` |
| feed-reader | 13 → 12 → 12 → 0 (19) | a `let` assigned once per `switch` case, nested case patterns, `inout` closure parameters (19) | nothing since round 19; the draft is the app | — |
| repo-browser | 13 → 11 → 10 | `.number.notation(.compactName)` (16), `Link` (17) | `String` URLs, initials in a circle instead of `AsyncImage`, the address as text instead of `Link` | `URL` and nested types in `Decodable`, `switch` over `String?`, `AsyncImage`, `.quaternary` as a value |

Drafts passing `dui check --platform ios` unchanged: 1 of 10 before round 16 (82 diagnostics, `ios/first-drafts/check-output.txt`), 1 of 10 after it (52, `check-output-after.txt`), and 5 of 10 after round 17 (38, `check-output-r17.txt`): `timeline`, `landmarks`, `reminders`, `hacker-news` and `weather`. Each count is a lower bound, because checking stops inside a failed statement. `ios/landmarks.swift`, `reminders.swift`, `hacker-news.swift` and `weather.swift` are now the drafts themselves.

All five run unchanged in the simulator. `landmarks`, `reminders` and `timeline` were compared with their `swiftc` builds unchanged and matched pixel for pixel; `timeline` and `reminders` read the clock, so those comparisons matched only because both builds drew within the same second, and their `Conformance/iOS/Apps/` copies with a fixed date are the comparisons that stay deterministic. `hacker-news` and `weather` fetch from the internet, which no test may reach, so their unchanged `swiftc` builds were not run: the engine runs them in `DUIHost`, which grants no network, and shows their error states, and their `Conformance/iOS/Apps/` copies, now the drafts with the JSON read from a literal, are compared. Both differ from `swiftc` only in the glass highlight of the segmented `Picker` in their principal toolbar item.

On macOS, a release `dui check` of the ten Mac first drafts accepts 2 of 10 at the start and at the end of round 17, `timeline` and `weather`, with 43 and then 40 diagnostics (`first-drafts/check-output-r17.txt`); the census accepts 21 of 40 before and after. The Mac `timeline` draft runs with no trap and the Mac `weather` draft shows its error state without a network grant; neither is pixel-compared, because one reads the clock and the other the network.

What the comparison found in round 17: horizontal `BarMark`s with `String` values along y placed their axis labels lower in the engine than in a `swiftc` build on iOS, though they match on macOS, so that spelling is now rejected on iOS and the iPhone apps plot categories along x; vertical bars still differ in the anti-aliasing of their rounded corners on iOS (`chart-bars-styled`, `food-truck`, `expenses`). Text inside a `.medium` detent sheet and over its Liquid Glass backdrop (`timeline`'s compose sheet), a confirmation dialog's button fill, and a segmented `Picker` in a principal toolbar item (`hacker-news`, `weather`) still differ by a few levels; `Docs/Pending.md` lists what was ruled out. In all, 44 of the 53 programs in `Scripts/ios-programs/compared.json` match their `swiftc` builds.

## Rounds 18 and 19

A release `dui check` of the unchanged drafts (`first-drafts/check-output-r19.txt`, `ios/first-drafts/check-output-r19.txt`) accepts 6 of 10 Mac drafts, up from 4 at the start of round 19 (`check-output-r18.txt`, where `weather`'s only line is a warning that its host is not granted), and 8 of 10 iPhone drafts, up from 6. Mac: `expenses`, `reminders`, `timeline`, `weather`, `feed-reader` and `food-truck`, with 19 diagnostics left, down from 33. iPhone: `expenses`, `feed-reader`, `food-truck`, `hacker-news`, `landmarks`, `reminders`, `timeline` and `weather`, with 17 left, down from 38. The census accepts 22 of its 40 programs at the start and at the end of round 19, and 21 at the base of round 18.

Round 19 added what the new passes needed: a `let` declared with a type and assigned once in each branch of the `if` or `switch` that follows it, optional patterns such as `case .some(.inbox)`, `case nil` and `case "a"?`, exhaustiveness through nested payloads such as `.smart(.today)`, `(inout Article) -> Void` closures called with `&`, `==` on dictionaries and synthesized `Hashable` for structs holding them, `==` on `Color` values, unlabeled tuples in a `map` whose result is an array of labeled tuples, `.background.secondary` and `.pink.gradient` as styles, and stored property defaults that read a global.

`expenses`, `reminders`, `feed-reader` and `food-truck` in `Examples/` and `Examples/ios/` are now the drafts themselves. On the Mac, `food-truck`'s first screen matches its `swiftc` build pixel for pixel and its orders flow interactively; `expenses`' first screen and add flow match; `feed-reader` and `reminders` are split views the engine draws with its own layout and read the clock, so they are checked by the examples engine test and by eye. On the iPhone, `food-truck` and the `feed-reader` copy with a fixed date match their `swiftc` builds in the simulator; `Docs/Pending.md` lists the comparisons that still differ and what is left in each failing draft.

## Round 20

A `dui check` of the unchanged drafts (`first-drafts/check-output-r20.txt`, `ios/first-drafts/check-output-r20.txt`) accepts 8 of 10 Mac drafts, up from 6, and all 10 iPhone drafts, up from 8. The Mac `scrums` and `repo-browser` drafts and the iPhone `scrums` and `repo-browser` drafts are new; `repo-browser`'s only line is a warning that its host is not granted. Still out on the Mac: `hacker-news`, for a generic `enum LoadState<Value>` and a generic decoding function, and `landmarks`, for a `NavigationLink` with a destination in a split view's sidebar. Neither was attempted this round.

Round 20 added what the new passes needed: custom `LabelStyle` and `ButtonStyle` structs applied by instance or through `extension LabelStyle where Self == ...`, computed properties with `get` and `set` and bindings through them passed to controls, `Slider(value:in:step:)` with steps SwiftUI can take, `Text(Duration.seconds(n), format: .time(pattern:))`, `URL` fields in `Decodable` types and `URL` as `Hashable`, `.quaternary.opacity(0.5)` as a style, `$0` in `navigationDestination` content, and `AsyncImage` in its plain, content and placeholder, and phase forms, loaded through the program's network policy and the session's transport. Without a network grant the avatars keep their placeholders.

`scrums` and `repo-browser` in `Examples/` and `Examples/ios/` are now the drafts themselves, and their screenshots are redrawn; `repo-browser.png` comes from the draft with the comparison copy's JSON in a string literal. On the iPhone, the `repo-browser` comparison copy is now the draft with that literal and matches its `swiftc` build over four frames; `scrums` matches except for its edit sheet's toolbar, which also varies between two runs of the engine build. The Mac interactive copies `example-scrums.swift` and `example-repo-browser.swift` still hold the adapted apps. In all, 53 of the 59 programs in `Scripts/ios-programs/compared.json` match, two of them inside measured noise bands; `Docs/Pending.md` lists the rest.

## Round 21

A `dui check` of the unchanged drafts (`first-drafts/check-output-r21.txt`, `ios/first-drafts/check-output-r21.txt`) gives the same result as round 20: 8 of 10 Mac drafts and all 10 iPhone drafts. Still out on the Mac: `hacker-news`, for its generic `enum LoadState<Value>` and generic `fetch<T: Decodable>`, and `landmarks`, for a `NavigationLink` with a destination in a split view's sidebar, which needs the split view to give its detail column a navigation stack that sidebar links replace. Neither was attempted this round; round 21 went to the review findings, `ViewModifier` structs and `extension View` methods, and stored defaults that read globals.

The Mac interactive copies `example-scrums.swift` and `example-repo-browser.swift` now run the drafts inside a `ContentView` that gives them a window size; the repo-browser copy reads the comparison JSON from a literal and leaves out `onSubmit(of: .search)`, whose control `swiftc` and the engine number differently. On the iPhone, `Scripts/test-ios.sh compare` matched 55 of 59 programs: the weather toolbar picker, the scrums edit sheet and the timeline compose sheet still differ as in round 20, and `Examples/ios/timeline.swift` differed in its first frame, where `Text(post.createdAt, style: .relative)` reads the clock.

The 40 census prototypes now live in `Examples/census/`, and `Scripts/census.sh [macos|ios]` checks them and prints the count: 22 of 40 on macOS and 27 of 40 on iOS, before and after this round.

## Round 22

A `dui check` of the unchanged drafts (`first-drafts/check-output-r22.txt`, `ios/first-drafts/check-output-r22.txt`) accepts 9 of 10 Mac drafts, up from 8, and all 10 iPhone drafts. The Mac `landmarks` draft now passes: a `NavigationLink` with a destination in a split view's sidebar `List` selects its row and shows its destination in the detail column, and `Examples/landmarks.swift` is now the draft, with its screenshot redrawn. It is not compared with a `swiftc` build, because the engine draws its own split layout and the interactive harness cannot click a list selection row; an engine test drives it instead. The Mac `hacker-news` draft's `LoadState<[Story]>` now resolves, because generic structs and enums are specialized per use; it still needs a generic function over `T.Type` and, on macOS, `ContentUnavailableView` with closures, which stays rejected. The census accepts 22 of 40 on macOS and 27 of 40 on iOS, unchanged.

## Round 23

A `dui check` of the unchanged drafts (`first-drafts/check-output-r23.txt`, `ios/first-drafts/check-output-r23.txt`) accepts 9 of 10 Mac drafts and all 10 iPhone drafts, as in round 22. The Mac `hacker-news` draft now gets past its generic `item<T: Decodable>(_ type: T.Type, id: Int)`, which is specialized per call, and its `ContentUnavailableView` with closures, which macOS accepts when it holds no other one; it stops at `.refreshable`, which macOS rejects because nothing runs the action there, so it is not an example yet and no screenshot changed. The census accepts 23 of 40 on macOS and 28 of 40 on iOS, up from 22 and 27: the calculator now checks, through range patterns over strings and `ForEach` rows identified by arrays of strings. On the iPhone, sidebar links with destinations and `NavigationLink(value:)` rows in a split view now push natively and match their `swiftc` builds.

## Round 24

A `dui check` of the unchanged drafts (`first-drafts/check-output-r24.txt`, `ios/first-drafts/check-output-r24.txt`) accepts all 10 Mac drafts, up from 9, and all 10 iPhone drafts. `.refreshable` is now accepted on macOS as SwiftUI's own modifier, which draws no control there and whose action nothing on macOS runs, as in a `swiftc` build, so the Mac `hacker-news` draft runs unchanged and `Examples/hacker-news.swift` is now the draft, fetching from `hacker-news.firebaseio.com`, with both screenshots redrawn. `Conformance/Interactive/example-hacker-news-first-draft.swift` is the draft with its network calls replaced by JSON literals and a button that switches between the loaded list and the first story's detail, compared with its `swiftc` build; the list rows themselves cannot be clicked by the harness. `Scripts/census.sh` passes 24 of 40 on macOS, up from 23, and 28 of 40 on iOS, as before.

## Round 25

Round 25 added drawing: `CGPoint`, `CGSize` and `CGRect`, `Path` values, strokes with `StrokeStyle`, trims and custom `Shape` structs. A `dui check` of the unchanged drafts (`first-drafts/check-output-r25.txt`, `ios/first-drafts/check-output-r25.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 24. `Scripts/census.sh` passes 26 of 40 on macOS, up from 24, and 30 of 40 on iOS, up from 28: the flight pass now draws its dashed `Line: Shape`, and the sleep tracker's goal rule takes `lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))`. The poll still stops at `GeometryReader`, which stays rejected.

## Round 26

Round 26 added functions and methods with one `inout` parameter and `GeometryReader` with `proxy.size` and `proxy.frame(in: .local)`. A `dui check` of the unchanged drafts (`first-drafts/check-output-r26.txt`, `ios/first-drafts/check-output-r26.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 25. `Scripts/census.sh` passes 27 of 40 on macOS, up from 26, and 31 of 40 on iOS, up from 30: the poll now sizes its result bars with `GeometryReader`. Five of the 13 macOS failures are iPhone programs whose iOS-only APIs are correct rejections on macOS (`navigationBarTitleDisplayMode`, `tabViewStyle(.page)`, `keyboardType`, `Color(.secondarySystemBackground)`, `presentationDetents`), so the engine accepts 27 of the 35 programs that use no iOS-only API; whether all 35 build for macOS with `swiftc` was not checked. The rest stop at `ScrollViewReader` (chat), `Timer` and `onReceive` (timer), an interpolated caught error that may be a `URLError` or `DecodingError`, whose Foundation text the engine cannot match and which no narrower form covers (quiz), adaptive grid columns (photo grid), `ColorPicker`, and the chart closures and modifiers `chartYAxis { }`, `chartXSelection(value:)` and `chartBackground`.

## Round 27

Round 27 made host resources unreachable, so programs that read layout keep their network grants, and added `chartBackground { _ in }`, `chartOverlay { _ in }` and `chartXAxis` or `chartYAxis` with one `AxisMarks`. A `dui check` of the unchanged drafts (`first-drafts/check-output-r27.txt`, `ios/first-drafts/check-output-r27.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 26. `Scripts/census.sh` passes 29 of 40 on macOS, up from 27, and 33 of 40 on iOS, up from 31: the bar chart and the pie chart now pass. The rest stop at the five iOS-only APIs on macOS, `ScrollViewReader` (chat), `Timer` and `onReceive` (timer), an interpolated caught error (quiz), adaptive grid columns (photo grid), `ColorPicker`, and `chartXSelection(value:)` with `chartXScale` (line chart).

## Timings

Release build on the test Mac, middle of `dui bench`'s runs. `check` is a cold `dui check` process, launch included; compile is parse, resolve and emit.

| App | Lines | Cold `check` | Compile | First view | First frame | Press to frame | Longest stall |
|---|---|---|---|---|---|---|---|
| timeline | 212 | 23 ms | 2.74 ms | 0.11 ms | 12.9 ms | 5.3 ms | 30.9 ms |
| hacker-news (literal) | 212 | 30 ms | 2.63 ms | 0.02 ms | 2.1 ms | — | — |
| feed-reader | 188 | 20 ms | 2.88 ms | 0.15 ms | 28.7 ms | — | — |
| landmarks | 198 | 23 ms | 2.35 ms | 0.15 ms | 17.1 ms | 5.6 ms | 3.5 ms |
| scrums | 257 | 24 ms | 3.69 ms | 0.07 ms | 4.9 ms | 13.5 ms | 8.9 ms |
| food-truck | 223 | 20 ms | 3.21 ms | 0.37 ms | 23.4 ms | — | — |
| weather (literal) | 206 | 25 ms | 2.92 ms | 0.05 ms | 2.5 ms | — | — |
| reminders | 193 | 20 ms | 2.91 ms | 0.04 ms | 16.3 ms | — | — |
| repo-browser (literal) | 201 | 24 ms | 2.98 ms | 0.07 ms | 8.4 ms | 5.7 ms | 35.5 ms |
| expenses | 194 | 20 ms | 3.27 ms | 0.16 ms | 19.8 ms | — | — |

`bench` presses the first button of each screen and measures the first frame before any `.task` runs, so the fetching apps' first frame is their loading state. Over 16 ms: the first frames of the split views, tab views and charts, which is SwiftUI laying out AppKit-backed containers while the engine's part stays under 0.3 ms, and two stalls: timeline's first button opens the compose sheet, whose card and text field lay out in one pass, and repo-browser's first button starts a search whose result rebuilds the list.

Round 28 paced geometry-driven rebuilds to one per display frame, and added adaptive grid columns, `ScrollViewReader` with `scrollTo`, `chartXScale(domain:)` and `chartYScale(domain:)` over ranges of numbers, and `chartXSelection(value:)`. A `dui check` of the unchanged drafts (`first-drafts/check-output-r28.txt`, `ios/first-drafts/check-output-r28.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 27. `Scripts/census.sh` passes 32 of 40 on macOS, up from 29, and 36 of 40 on iOS, up from 33: the chat, the photo grid and the line chart now pass. The rest stop at the five iOS-only APIs on macOS, `Timer` and `onReceive` (timer), an interpolated caught error (quiz), `ColorPicker`, whose system panel and sheet open outside the program, and, on iOS, `indexViewStyle(.page(backgroundDisplayMode:))` (onboarding), a style function with an argument that the generator does not read.

Round 29 supported generic view structs, generic view methods and `some View` parameters by type erasure. A `dui check` of the unchanged drafts (`first-drafts/check-output-r29.txt`, `ios/first-drafts/check-output-r29.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 28, since none of them needed a generic view after their rewrites. `Scripts/census.sh` passes 32 of 40 on macOS and 36 of 40 on iOS, unchanged: no census prototype declares a generic view.

Round 30 made erased generic views strict, so a program the engine accepts with them still compiles with `swiftc`, and added content closures that take values, such as `@ViewBuilder let row: (String) -> Row`, generic view methods that mix `View` and data type parameters, scroll ids keyed by their Swift type, and `indexViewStyle(.page(backgroundDisplayMode:))` on iOS. A `dui check` of the unchanged drafts (`first-drafts/check-output-r30.txt`, `ios/first-drafts/check-output-r30.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 29. `Scripts/census.sh` passes 32 of 40 on macOS, unchanged, and 37 of 40 on iOS, up from 36: the onboarding pages now pass. The rest stop where round 28 listed, except onboarding on iOS.

Round 31 supported generic view structs that mix `View` and data type parameters, such as `struct CardList<Item: Identifiable, Row: View>: View` and `struct Selector<Value: Hashable, Label: View>: View` with a `@Binding var selection: Value`, specialized at each call from its argument types. A `dui check` of the unchanged drafts (`first-drafts/check-output-r31.txt`, `ios/first-drafts/check-output-r31.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 30. `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 30; every macOS failure with one diagnostic is a deliberate rejection: an API macOS lacks, printing a Foundation error, `ColorPicker` or a `.medium` detent.

Round 32 fixed round 31's review findings and added no support: every resolver probe now restores everything it wrote, mixed generic view arguments resolve once, literal arguments that bind one type parameter are unified as Swift does, and escaping captures through generic view content and optional closure parameters are rejected. A `dui check` of the unchanged drafts (`first-drafts/check-output-r32.txt`, `ios/first-drafts/check-output-r32.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 31. `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 31.

Round 33 fixed round 32's review findings and added no support: a mixed generic view argument whose types an earlier argument bound is resolved with its expected type, probes journal their table writes instead of copying the tables, the speculation budget is refilled for each top-level statement, field default and queued body, undone probes no longer count toward the generic function limit, and a non-escaping closure passed to an optional closure parameter is rejected. A `dui check` of the unchanged drafts (`first-drafts/check-output-r33.txt`, `ios/first-drafts/check-output-r33.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 32. `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, as in round 32.

Round 35 accepted `var` in view builders, several root views, bodies and helpers that end in `return`, ternaries and parenthesized views, and `if` and `switch` expressions as view helpers. A `dui check` of the unchanged drafts (`first-drafts/check-output-r35.txt`, `ios/first-drafts/check-output-r35.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 33. The census was not rerun. `first-drafts/check-output.txt` is the first round's record and keeps its old `var in a view builder` line.

Round 36 accepted strings as collections: `Character` and `Substring` written as types, iterating a string, the sequence methods on it, `Character` members such as `isLetter` and `wholeNumberValue`, `switch` over a `Character` with literal and range patterns, and `split` with `maxSplits:`, `omittingEmptySubsequences:` and `whereSeparator:`. A `dui check` of the unchanged drafts (`first-drafts/check-output-r36.txt`, `ios/first-drafts/check-output-r36.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 35. `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, unchanged, because no census prototype stopped at a string method.

Round 37 read conformances declared in extensions as if written on the type, let extensions add members to `Int`, `Double`, `String`, `Bool`, `Date` and static members to `Color`, and added `Comparable` structs and enums and the program's own protocols, with existentials, protocol extensions and generic constraints. A `dui check` of the unchanged drafts (`first-drafts/check-output-r37.txt`, `ios/first-drafts/check-output-r37.txt`) still accepts all 10 Mac drafts and all 10 iPhone drafts, with the same output as round 36. `Scripts/census.sh` passes 32 of 40 on macOS and 37 of 40 on iOS, unchanged, because no census prototype stopped at a conformance in an extension, a library extension, `Comparable` or a protocol.
