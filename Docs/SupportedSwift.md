# Supported Swift and limitations

Paper Plane accepts a subset of Swift 6. The available APIs depend on the target platform and OS version. Check a specific program with [`compileProgram`](../Sources/Engine/Engine.md#compile-a-program) or the [CLI](../Sources/PaperPlaneCLI/PaperPlaneCLI.md).

## Check a program

Run these commands from a checkout on macOS. The first checks a macOS example. The second checks an iOS example against the iOS bindings.

```sh
swift run paperplane check Examples/timeline.swift
swift run paperplane check Examples/ios/timeline.swift --platform ios
```

Both should exit with status 0. A successful check means the interpreter accepted the source. It does not exercise interactions, grant permissions or run the program on a device.

## What you can use

| Area | Supported examples | Limits to plan for |
|---|---|---|
| Swift | Structs, enums, functions, closures, extensions and generic functions | Generic classes and class inheritance are unsupported. Protocols and result builders have limited support. |
| SwiftUI | A `ContentView` with a no-argument initializer, `@State`, `@Binding`, `@Observable`, `@Environment` and `@ViewBuilder` | A headless program can omit the root view. Views cannot access ordinary non-observable class instances. |
| Lists and navigation | `List`, lazy stacks, grids, navigation and presentations | Rows are eager unless the host enables deferred rows and the resolver can defer them safely. [Presentation behavior varies by host](../SECURITY.md#embedding-untrusted-views). |
| Concurrency | Main-actor `async` functions, `await`, `.task`, `Task.sleep` and timers | Programs cannot choose a different executor. `actor`, `nonisolated`, `TaskGroup` and `DispatchQueue` are unsupported. |
| Charts | Marks over `Int`, `Double`, `String` and `Date`, numeric and date selections | Some axis configurations and range selections are unavailable. See the [expense chart](../Examples/expenses.swift). |
| Drawing | Pure `Canvas` callbacks, custom shapes and local drag and spatial tap gestures | Drawing has a work budget. Keep side effects out of drawing callbacks. See the [bike](../Examples/seven-speed-bike.swift). |
| Data | Host-approved HTTPS requests, location, host data (`HostData.read`, `text`, `next`) and host actions (`Host.emit`, or `Host.call` for a JSON reply) | The host grants each capability, can describe names and shapes in a [manifest](../Sources/Engine/Engine.md#host-manifest), and approves calls. Catch a failed call as `HostFailure`: SwiftUI also has a `Host` type, so `Host.Failure` is ambiguous beside it. Programs cannot read arbitrary files, start processes or load native code. See [network policy](../Sources/Engine/Engine.md#network). |
| Modules | Multiple source files and imports from [design-system packages](../Sources/PaperPlaneCLI/PaperPlaneCLI.md#import-a-design-system) | Only public declarations cross module boundaries. Package source must use the same Swift subset. |

## When a program fails

- **Rejected during compilation.** Read the diagnostic code, source position and item. For example, [an actor declaration](../Conformance/Rejected/actor-declaration.swift) produces `unsupportedSyntax`.
- **Stopped during execution.** Read the trap or `ProgramSession.failure` before closing the session. An invalid array index can compile and still trap at runtime.
- **Request refused.** Check the host's grants and refusal records. A successful compile does not authorize a network request.
- **Different result from Swift.** Check the [approved differences](AcceptedDivergences.md), including side effects in generic view content and lifecycle callback ordering. Other differences may be bugs.

## Compatibility with Swift

The goal is for every accepted program to compile with `swiftc` and match its behavior, subject to the approved differences. The [conformance suite](../Tests/ConformanceTests/ConformanceTests.md) compares selected programs with native builds. [Simulator comparisons](Development.md#ios-simulator) allow limited rendering noise.

There are open bugs in both directions. For example, Paper Plane accepts `["a"].map(String.init)` where Swift reports an ambiguous initializer. See [invalid Swift still accepted](Pending.md#invalid-swift-still-accepted) and [valid Swift still refused](Pending.md#valid-swift-still-refused) for the engineering backlog.

## Distribution

If your app downloads or executes generated code, review Apple's [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/), particularly sections 2.5.2 and 4.7. Consider what functionality the code adds and which native APIs your app exposes. Platform support alone does not establish eligibility for App Store distribution.
