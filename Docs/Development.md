# Development

## Build and test a checkout

Use Xcode 27 with Swift 6.4. Check `swift --version` and set `DEVELOPER_DIR` to the Xcode installation's `Contents/Developer` if needed. Run builds and tests one at a time from the repository root.

```sh
Scripts/build-swiftsyntax-frameworks.sh
export PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1
swift test
```

Build the frameworks once and again after a compiler or SwiftSyntax update. Export the variable in each new shell before using SwiftPM in this checkout. Debug builds of SwiftSyntax from source can exceed compile-time test limits. Apps consuming the package normally use the pinned source dependency.

Run `Scripts/check-standalone.sh` to build the [standalone package](../Integration/Standalone/Package.swift) from scratch with SwiftSyntax from source. It checks both library products, runs the headless and offscreen examples and verifies the headless app links no UI frameworks. It uses the local checkout by path.

If compilation takes minutes or a compiler process grows beyond a few GB, identify the expensive file. A single generated collection literal once consumed 58 GB and two builds exhausted disk space with swap. See the [generator's table layout](../Sources/BindingGenerator/BindingGenerator.md#what-it-builds).

## SwiftSyntax and SDK updates

The manifest selects prebuilt frameworks by environment variable because SwiftPM caches manifest results and can miss filesystem changes. The source version is pinned by `swiftSyntaxVersion` in `Package.swift`.

1. Select Xcode 27 with `DEVELOPER_DIR` if needed. Check `swift --version` against the `COMPILER` file under `Vendor/SwiftSyntax/<version>`. Compiled modules require an exact compiler match.
2. Run `Scripts/build-swiftsyntax-frameworks.sh` after compiler or pin changes. Allow about nine minutes for macOS, simulator and device slices. Keep library evolution off. It made parsing 14 times slower. Do not link the toolchain's `lib/swift/host` libraries, which require Xcode on the consumer's machine. SwiftPM's prebuilt SwiftSyntax only covers macro targets.
3. After Xcode updates, check `xcrun --sdk macosx --show-sdk-version` and update `macOSSDKVersion`. The CLI records this SDK because SwiftUI selects behavior by linked SDK and SwiftPM would record the deployment target. Run `PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift run bindgen` against both SDKs and check the generated platform availability.

The framework script uses the deprecated `swift build --build-system native` option. Revisit it when SwiftPM removes that option.

In debug builds, compiling a program with 40,000 child views took 7.0 s of CPU time with source SwiftSyntax and 1.8 s with the frameworks. Release builds of `compile-500-lines.swift` took 3.58 ms and 3.65 ms respectively over five alternating runs (medians). Use release builds for performance claims.

## Programs and tests

Pass repeatable `--include <library.swift>` arguments to `run`, `check`, `render` or `bench`. Use `--module` for named libraries and `--package <Name.paperplane>` for design-system packages. See the [CLI guide](../Sources/PaperPlaneCLI/PaperPlaneCLI.md).

```sh
PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift build -c release
.build/release/paperplane bench <file.swift>
```

Compare with the [benchmark baselines](../Benchmarks/Benchmarks.md). Debug UI tests exercise real clicks and typing against compiled programs and catch large regressions. Engine-only benchmarks miss most SwiftUI and bridge costs.

- `PAPER_PLANE_ONLY=name,other` selects conformance programs by path substring. The harness caches compiled results in `.build/conformance-cache`. Use it for trapping programs too, since redirected stdout can lose buffered output.
- `PAPER_PLANE_FULL_SWEEP=1` forces the extreme-value sweep even if the bridge, VM, bytecode, generator and test file are unchanged. Keep the 15,000-draw budget counting real draws. Sample values and draw chart content twice per number in a chart, compared with nine draws for views.
- Keep effects out of rendering comparisons. SwiftUI controls when and how often it evaluates `body`, `Menu`, `GroupBox` and `contextMenu` closures. Keep task sleeps short and output independent of timing. The interactive harness waits for tasks to finish and rejects timers and clock reads.
- For snapshots and live tests, see [window and timing rules](../Sources/EngineHarness/EngineHarness.md#test-windows-and-timing) and [conformance checks](../Tests/ConformanceTests/ConformanceTests.md#adding-a-check).

## Checks on GitHub

[Checks](../.github/workflows/checks.yml) runs on every push to `main` on GitHub's standard `xcode-27` machine, which is free for public repositories. Do not add a self-hosted runner while the repository is public, since a pull request could run its code there.

GitHub cancels a job that waits about 15 minutes without getting a machine, with "The job was not acquired by Runner of type hosted even after multiple attempts". This is a [known shortage of its macOS machines](https://github.com/actions/runner-images/issues/15291), not a failed check. [Retry checks](../.github/workflows/retry-checks.yml) starts such a run again, up to 10 attempts in all. It leaves a job that ended for any other reason alone, and an older run too, because starting that again would cancel the newer one. It checks for a newer run just before it starts one, so a push in that same second can still be cancelled and then needs a restart by hand.

## iOS simulator

Keep simulator builds separate from macOS builds.

```sh
PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1 swift build --scratch-path .build/ios --triple arm64-apple-ios26.0-simulator --sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" --target Engine
Scripts/run-ios.sh <file.swift> [image.png]
```

The scripts assemble a release `PaperPlaneHost.app` and use the existing iPhone 17 on iOS 27.2. Override with `PAPER_PLANE_IOS_DEVICE` and `PAPER_PLANE_IOS_RUNTIME`. Never create, erase or delete devices or download runtimes. By default the scripts boot a simulator only if none is running and shut down only what they boot. To run alongside another simulator, set `PAPER_PLANE_IOS_ALONGSIDE=1`. The scripts check for at least 1.5 GB free or inactive, then address their own device by UDID.

Run `Scripts/test-ios.sh <slice>` separately for each slice. A combined run can take about 17 minutes.

| Slice | Coverage |
|---|---|
| `accepted` | Compare printed output with macOS using the same [capability fixtures](../Conformance/capability-fixtures.json). Exclude package fixtures until the simulator host loads them. |
| `sample` | Validate sample programs and examples and draw their first frame. |
| `extreme` | Check nesting at 12 and 13 levels, rapid presentations and extreme numeric arguments. Add cases for new iOS-only numeric APIs and containers to the [extreme list](../Scripts/ios-programs/extreme.txt). |
| `bench` | Run simulator benchmarks. |
| `resources` | Compare drawing and output before and after adding host strings, assets and images. |
| `compare` | Compare [listed programs](../Scripts/ios-programs/compared.json) with simulator apps built by `swiftc` and cached under `.build/ios/native-cache`. |

For `compare`, narrow the run with `PAPER_PLANE_IOS_ONLY=name,other`. [IOSDriver](../Sources/IOSDriver/IOSDriver.md) drives both apps through accessibility inside each app. External `idb` and `axe` cannot tap with Xcode 27's SimulatorKit layout.

Require matching output and screenshots. Allow at most 16 differing pixels per frame for Liquid Glass bar-button variation. Add `noiseBands` entries as `frame:top:bottom` pixel rows only after measuring differences between two compiled runs. A frame passes as noise only when all differences fall in the measured band.

A program's `lazyRowTurns` can be `deferred` (defer all but the first row each turn) or `unbounded`. Override with `PAPER_PLANE_IOS_LAZY_ROW_TURNS`. The script passes it as `PAPER_PLANE_LAZY_ROW_TURNS` only to the test host.
