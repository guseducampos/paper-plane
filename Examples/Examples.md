# Example programs

Open a program to see its complete Swift source. Each row links to the macOS version first, followed by its iOS variant. The screenshots show the first screen on each platform where a capture is available.

## Render an example

Run these commands from the repository root on macOS.

```sh
swift run paperplane check Examples/timeline.swift
swift run paperplane render Examples/timeline.swift timeline.png --live
```

The check exits with status 0. Open `timeline.png` to see the timeline. To interact with a program, [embed its source](../Sources/PaperPlane/PaperPlane.md#embed-a-view) in a host app.

## Apps

| Source | Try this | Network host | Screenshots |
|---|---|---|---|
| [timeline](timeline.swift) · [iOS](ios/timeline.swift) | Boost and favorite posts, open a thread, compose in a sheet | none | [macOS](screenshots/timeline.png) · [iOS](screenshots/ios/timeline.png) |
| [hacker-news](hacker-news.swift) · [iOS](ios/hacker-news.swift) | Top stories fetched as JSON, story detail with comments, reload, loading and error states | `hacker-news.firebaseio.com` | [macOS](screenshots/hacker-news.png) · [iOS](screenshots/ios/hacker-news.png) |
| [feed-reader](feed-reader.swift) · [iOS](ios/feed-reader.swift) | Three-column split view: smart feeds and feeds, articles, reader pane with read/star toggles | none | [macOS](screenshots/feed-reader.png) · [iOS](screenshots/ios/feed-reader.png) |
| [landmarks](landmarks.swift) · [iOS](ios/landmarks.swift) | Favorites filter, detail view with favorite toggle, featured categories tab | none | [macOS](screenshots/landmarks.png) · [iOS](screenshots/ios/landmarks.png) |
| [scrums](scrums.swift) · [iOS](ios/scrums.swift) | Meeting cards, detail view, edit sheet, live meeting timer (`.task(id:)` + `Task.sleep`) | none | [macOS](screenshots/scrums.png) · [iOS](screenshots/ios/scrums.png) |
| [food-truck](food-truck.swift) · [iOS](ios/food-truck.swift) | Dashboard with stat cards, weekly and top-donuts Swift Charts, searchable orders tab | none | [macOS](screenshots/food-truck.png) · [iOS](screenshots/ios/food-truck.png) |
| [weather](weather.swift) · [iOS](ios/weather.swift) | Current conditions, 24-hour forecast row, 10-day list, °C / °F toggle | `api.open-meteo.com` | [macOS](screenshots/weather.png) · [iOS](screenshots/ios/weather.png) |
| [reminders](reminders.swift) · [iOS](ios/reminders.swift) | Sidebar lists, complete, add, delete, and reorder reminders, new-reminder sheet with due date and priority | none | [macOS](screenshots/reminders.png) · [iOS](screenshots/ios/reminders.png) |
| [repo-browser](repo-browser.swift) · [iOS](ios/repo-browser.swift) | Search field, live JSON results, repository detail with stats | `api.github.com` | [macOS](screenshots/repo-browser.png) · [iOS](screenshots/ios/repo-browser.png) |
| [expenses](expenses.swift) · [iOS](ios/expenses.swift) | Budget `Gauge`, `Dictionary(grouping:)` totals in a `SectorMark` donut chart, add form, settings tab | none | [macOS](screenshots/expenses.png) · [iOS](screenshots/ios/expenses.png) |
| [seven-speed-bike](seven-speed-bike.swift) · [iOS](ios/seven-speed-bike.swift) | Vector `Canvas` bike with explode slider, subsystem isolation, spinning crank/spokes (`Timer.publish`), braking, hill power model, and 7-gear chart | none | [macOS](screenshots/seven-speed-bike.png) |

## Network access

To fetch data, the host must supply a [network grant](../Sources/Engine/Engine.md#network). The CLI uses `--allow-host` for validation and headless execution only. Screenshots produced by `render` keep network access disabled. This command checks the weather example without fetching a forecast.

```sh
swift run paperplane check Examples/weather.swift --allow-host api.open-meteo.com
```

With no grant, the apps show their own error screens. See [Weather](screenshots/weather-host-not-allowed.png), [Hacker News](screenshots/hacker-news-host-not-allowed.png) and [Repository browser](screenshots/repo-browser-host-not-allowed.png).

## What the tests cover

- [Engine tests](../Tests/EngineTests/ExamplesTests.swift) check that every macOS example validates, builds a root view and releases its objects. They also check the error screens for missing network grants.
- [Interactive comparisons](../Conformance/Interactive) replay the main flows in expenses, food truck, Hacker News, landmarks, repository browser, scrums, timeline and weather against native builds. Network fixtures use local JSON.
- [First-screen comparisons](../Conformance/Rendered/Apps/Examples) cover timeline, food truck and expenses. The [iOS simulator suite](../Docs/Development.md#ios-simulator) has its own [program list](../Scripts/ios-programs/compared.json) and screenshot tolerances.

To check the original drafts, see the [macOS](first-drafts) and [iOS](ios/first-drafts) folders. Run `Scripts/census.sh macos` or `Scripts/census.sh ios` for the separate [prototype collection](census).

See [example timings](../Benchmarks/Benchmarks.md#example-programs) for the measured workloads.
