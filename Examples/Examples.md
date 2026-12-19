# Examples

Eleven standalone single-file apps that rebuild recognizable screens of well-known SwiftUI apps, Apple samples, and interactive visualizations. All code and data are original.

Run or validate any example with `paperplane`:

```sh
swift build -c release
.build/release/paperplane render Examples/timeline.swift timeline.png --live
.build/release/paperplane check Examples/weather.swift --allow-host api.open-meteo.com
```

A host app embeds an example with `ProgramSession` and `ProgramView`. The three apps that fetch over the network require explicit host grants via `NetworkPolicy(allowedHosts:)` (or `--allow-host` in `paperplane`). Without a grant, each shows its own error state, verified by `Tests/EngineTests/ExamplesTests.swift` and captured in `screenshots/*-host-not-allowed.png`.

## Apps

| File | Resembles | Allowed hosts | Main flow |
|---|---|---|---|
| `timeline.swift` | Mastodon home timeline (Ice Cubes) | none | Boost and favorite posts, open a thread, compose in a sheet |
| `hacker-news.swift` | Hacker News reader | `hacker-news.firebaseio.com` | Top stories fetched as JSON, story detail with comments, reload, loading and error states |
| `feed-reader.swift` | NetNewsWire | none | Three-column split view: smart feeds and feeds, articles, reader pane with read/star toggles |
| `landmarks.swift` | Apple's Landmarks sample | none | Favorites filter, detail view with favorite toggle, featured categories tab |
| `scrums.swift` | Apple's Scrumdinger sample | none | Meeting cards, detail view, edit sheet, live meeting timer (`.task(id:)` + `Task.sleep`) |
| `food-truck.swift` | Apple's Food Truck sample | none | Dashboard with stat cards, weekly and top-donuts Swift Charts, searchable orders tab |
| `weather.swift` | Weather app | `api.open-meteo.com` | Current conditions, 24-hour forecast row, 10-day list, °C / °F toggle |
| `reminders.swift` | Reminders app | none | Sidebar lists, complete, add, delete, and reorder reminders, new-reminder sheet with due date and priority |
| `repo-browser.swift` | GitHub repository browser | `api.github.com` | Search field, live JSON results, repository detail with stats |
| `expenses.swift` | Expense tracker | none | Budget `Gauge`, `Dictionary(grouping:)` totals in a `SectorMark` donut chart, add form, settings tab |
| `seven-speed-bike.swift` | Interactive 7-speed bike explorer | none | Vector `Canvas` bike with explode slider, subsystem isolation, spinning crank/spokes (`Timer.publish`), braking, hill power model, and 7-gear chart |

Screenshots of each app's first screen are in `screenshots/` (macOS, rendered with `paperplane render --live`) and `screenshots/ios/` (iOS simulator, rendered by `Scripts/test-ios.sh`).

## macOS & iOS Coverage

- **Unchanged first drafts:** All 10 macOS first-draft apps in `Examples/first-drafts/` and all 10 iPhone first-draft apps in `Examples/ios/first-drafts/` pass `paperplane check` unchanged (`10/10` on macOS, `10/10` on iOS).
- **40-app prototype census:** `Scripts/census.sh [macos|ios]` checks 40 additional SwiftUI prototypes in `Examples/census/`, passing `32/40` on macOS and `37/40` on iOS (the remaining rejections are deliberate platform or safety limits such as `ColorPicker` and iOS-only APIs on macOS).
- **iOS simulator verification:**
  ```sh
  Scripts/run-ios.sh Examples/ios/timeline.swift timeline.png
  .build/release/paperplane check Examples/ios/first-drafts/landmarks.swift --platform ios
  ```
  `Scripts/test-ios.sh compare` builds each app in `Scripts/ios-programs/compared.json` with `swiftc` for the iOS simulator, drives both the compiled app and `PaperPlaneHost` through `IOSDriver`, and compares stdout and screenshots pixel for pixel (allowing up to 16 pixels of Liquid Glass variance).

## Under the Conformance Harness

- `Conformance/Interactive/example-*.swift` replays each app's main flow against a compiled `swiftc` build (except `feed-reader` and `reminders`, which use `NavigationSplitView` and are verified by `ExamplesTests`).
- `Conformance/Rendered/Apps/Examples/` compares the first screen of `timeline`, `food-truck`, and `expenses` pixel for pixel against `swiftc`.
- Network-fetching comparison copies read their JSON from string literals so tests stay deterministic and never hit external servers.

## Timings

Release medians on Apple Silicon (`paperplane bench`). `Cold check` includes CLI process startup; `Compile` is parse, resolve, and emit.

| App | Lines | Cold `check` | Compile | First view | First frame | Press to frame | Longest stall |
|---|---|---|---|---|---|---|---|
| `timeline.swift` | 212 | 23 ms | 2.74 ms | 0.11 ms | 12.9 ms | 5.3 ms | 30.9 ms |
| `hacker-news.swift` (literal) | 212 | 30 ms | 2.63 ms | 0.02 ms | 2.1 ms | — | — |
| `feed-reader.swift` | 188 | 20 ms | 2.88 ms | 0.15 ms | 28.7 ms | — | — |
| `landmarks.swift` | 198 | 23 ms | 2.35 ms | 0.15 ms | 17.1 ms | 5.6 ms | 3.5 ms |
| `scrums.swift` | 257 | 24 ms | 3.69 ms | 0.07 ms | 4.9 ms | 13.5 ms | 8.9 ms |
| `food-truck.swift` | 223 | 20 ms | 3.21 ms | 0.37 ms | 23.4 ms | — | — |
| `weather.swift` (literal) | 206 | 25 ms | 2.92 ms | 0.05 ms | 2.5 ms | — | — |
| `reminders.swift` | 193 | 20 ms | 2.91 ms | 0.04 ms | 16.3 ms | — | — |
| `repo-browser.swift` (literal) | 201 | 24 ms | 2.98 ms | 0.07 ms | 8.4 ms | 5.7 ms | 35.5 ms |
| `expenses.swift` | 194 | 20 ms | 3.27 ms | 0.16 ms | 19.8 ms | — | — |

`paperplane bench` measures the first frame before any `.task` runs, so fetching apps report their loading state first frame. In every app, the engine's own view build stays under `0.4 ms`; frames over `16 ms` reflect SwiftUI/AppKit container layout (split views, tabs, charts, sheets).
