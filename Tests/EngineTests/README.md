# EngineTests

Tests for properties that comparing with `swiftc` cannot show: memory safety, resuming, and surviving hostile input. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

A Swift Testing target, run with `swift test --filter EngineTests`.

## How it works

```mermaid
flowchart TD
    corpus["Conformance/Accepted programs"] --> leaks["No heap objects left after running"]
    corpus --> resume["Same output and outcome when paused at quantums 1 and 3"]
    trapping["Conformance/Trapping programs"] --> resume
    hostile["Generated hostile source"] --> reject["Rejected, never a crash or hang"]
    limits["Runaway programs"] --> trap["Stopped by a limit with the right reason"]
    errors["Broken programs"] --> reported["All diagnostics reported with lines"]
```

| Group | Examples |
|---|---|
| Heap | Every accepted program ends with zero live objects, except `self-referencing-closure.swift`, which forms a real cycle |
| Resume | Pausing at quantums 1 and 3 across accepted and trapping programs changes neither output nor outcome. Quantums from -1 to 2 run each call once, and the step limit stops a program at any quantum |
| Views | Building a root view leaves nothing allocated, and traps and step limits while building it are reported |
| Actions | A runaway action stops at its limit, each action gets a full budget, a trap stops the program, unknown actions are ignored, and replaced closures are released. Ids follow the place in the tree: a stale action from a removed button runs nothing, a button after an `if` keeps its id, and the branches of an `if` never share one |
| Limits | Infinite loops, unbounded recursion, allocation, string growth, a growing array of `UUID`s, equality nested past the call depth, and printed output |
| Values | Random `UUID`s carry the version 4 and RFC 4122 variant bits |
| Library | Hostile `String(format:)` formats and mismatched arguments are rejected, huge library results stop at the memory limit, long searches are charged steps, and the library's preconditions trap instead of crashing the host. Sets and dictionaries of a million keys stop at the step limit, ones that grow without end stop at the memory limit, and a dictionary literal with a repeated key traps. The clock reads the host's time, and extreme dates, components and amounts trap with `invalidDate` instead of reaching Foundation, `Int.min` passed to every date call stops or completes without crashing the host, and a date picker's range evaluates each bound once, after its title |
| JSON | A decode paused at quantums 1 and 3 prints the same and stops at the same step; deep nesting, a recursive type 20,000 levels deep, numbers beyond `Int` and `Double`, lone surrogates, duplicate keys and long arrays decode or fail without crashing the host, a million elements stop at the memory limit, decoding charges steps, and decoded values leave nothing allocated |
| JSON encoding | A million-element array stops at the value limit before Foundation sees it, values up to the limit encode and one more stops, two million empty structs count toward the value limit though they write nothing to the tape, strings the host copies count toward the memory limit, 600 and 1,100 structs nested in structs encode on the large stack and throw, wide and deep types of empty arrays encode quickly, text up to the limit encodes and more stops, keys and raw values count toward it, conversions between `String` and `Data` stop past their limit, a trap in the encoding call leaves nothing allocated, 500 Codable structs check in linear time, a Codable generic struct is reported once, encoded bytes count toward the memory limit, encoding charges steps, an encode paused at quantums 1 and 3 prints the same and stops at the same step, values nested past Foundation's limit throw and past the engine's stop, recursion past the call depth limit stops in the VM, and encoding leaves nothing allocated, even after a trap |
| Network | The allowlist refuses parser-confusion URLs, userinfo, percent-encoded hosts, IPv4, IPv6, decimal, octal and hex address literals, `localhost`, other schemes and lookalike hosts, and allows listed hosts with any case, port or trailing dot; through a stub transport, a fetch decodes, refused requests, headers, bodies, methods and redirects throw `URLError` and are reported, transport failures and invalid bytes reach the program as errors, cancelling a task cancels its request, at most six requests run at once, the rate limit refuses the 61st request, and a slow and a large response leave the main thread free; `networkWarnings` lists literal URLs outside the policy. Against a loopback server inside the test process, through the real `URLSessionTransport`: a response is decoded and shown, a body over the limit is cut off while the server keeps sending, a redirect to another port or to `https://example.com` is refused with no connection to the target, a chain of 5 redirects is followed and a sixth fails, a response that never comes times out, cancelling closes the connection, no cookie or credential is stored or added, the concurrency and rate caps hold and recover after cancellations and errors, a slow and a 5 MB response leave the main thread free, closing while a response decodes releases everything, a 401 with a Basic challenge reaches the program, and requests carry a generic `User-Agent` and `Accept-Language`. Header names that are not tokens and values with line breaks are refused, refusals are capped, truncated and counted, `execute` keeps the rate limit, JSON input that would cost the host more than the memory limit traps before decoding, and 3,000 small decodes in a loop leave the main thread free |
| Capabilities | The resolver's capability table matches the public declarations of `Sources/Capabilities`, parsed with SwiftSyntax, including each error's description, and every field resolves a type; no engine target or the stub imports CoreLocation or MapKit or names a `CL` or `MK` type; through a stub provider, a granted run gets the provider's fix and timestamp, asked off the main thread, an ungranted or unprovided run is denied without asking, provider errors of any kind reach the program as `.denied` or `.unavailable` with fixed text, implausible fixes are unavailable, a coarse provider rounds what the program sees, `execute` keeps the rate limit and 48 concurrent `execute` runs answer without starving the provider; in a session, the fix arrives in a batch and the view shows it, a denial is reported to the host, cancelling a waiting task throws `CancellationError` and cancels the provider, a provider that never answers times out on the session's clock, a view that leaves ends its waiting task, two calls in flight get their own answers, calls past 4 in flight and past 10 a minute are unavailable, a loop that asks forever is bounded and leaves the main thread free, 10,000 calls stop at the task limit, quantum 1 and 3 give the same output, an answer after `close()` is dropped, and a session with a call in flight is released with or without closing |
| Caller stack | Compiling deep source from a 64 KB thread, which overflows without the compile thread |
| Navigation | Stacks nested through child views stop at the container limit, only active links build their destinations, a view that links to itself builds only the pushed levels, a popped screen loses its state while the root keeps its own, tab views and stacks nested through child views share the limit, and values of every supported type push their own destination |
| Selection | Pickers nested through child views stop at the container limit. A sheet builds its content only while presented and starts fresh each time, `dismiss()` pops a pushed screen in a sheet before it closes the sheet, a sheet presented from a sheet closes on its own, an item sheet follows its item, an alert's action runs before it closes, only the first of two sheets presented at once is built, an open sheet keeps its level when an earlier presentation asks for it and the waiting one shows once it closes or leaves the tree, an alert with an error names it in its diagnostic, and sheets presented from sheets stop at the limit. A tab's tag and a list row write their values and a list clears, a sidebar row selects what the detail shows, and split views nested through child views stop at the limit. The back button and `dismiss()` remove the last value of a program-owned path, and controls in a sheet write the presenting view's state |
| Tasks | On a `ManualClock`: a `.task` ticks and ends when cancelled, a `Task { }` from an action writes state after its sleep, a stored handle's `cancel()` ends a sleep with `CancellationError`, a task that outlives its view writes nothing visible, a task in a tight loop stops at the step limit, more than 256 live tasks trap, from `Task { }` or from 300 `.task` modifiers, a cancelled task that keeps looping with `Task.sleep` or `Task.yield()` lets its batch end, and live, keeps the main thread free, sleeping tasks are released when a session closes, and `.task(id:)` restarts. Live, many tasks sleeping and waking and a task in a tight loop leave the main thread free |
| Errors | An error thrown through deep recursion unwinds every frame or stops at the call depth limit, and a loop of throws and catches stops at the step limit |
| Failures | A view tree trap reports the line and column of the view, and a trap in an action becomes a typed `ProgramFailure` that closing the session clears |
| Rules | No file in an engine target imports AppKit or Cocoa or names an `NS` type outside Foundation's, so an iOS host stays possible |
| Hostile input | Operator chains, postfix chains, deep nesting, long `else if` chains, bracket nests, types and defaults that expand exponentially |

A new crash or hang found in the engine gets a test here. A wrong result gets a conformance program instead.

## Files

- `EngineTests.swift`: all of the above except the library group.
- `LibraryTests.swift`: the library group.
- `JSONTests.swift`: the JSON group.
- `JSONEncodingTests.swift`: the JSON encoding group.
- `NetworkTests.swift`: the network group and `StubTransport`.
- `CapabilityTests.swift`: the capability group, `StubLocationProvider` and `LocationHarness`.
- `LoopbackServer.swift` and `LoopbackNetworkTests.swift`: a socket server on `127.0.0.1` at a random port, and the network tests that use it.
- `NavigationTests.swift`: the navigation group.
- `SelectionTests.swift`: the selection and presentation group.
- `TaskTests.swift`: the task group.
- `LiveWindowThreadTests.swift`: 80 live windows opened and closed one after another leave the global dispatch queue running and few threads behind.
- `TimerLimitTests.swift`: timers under hostile programs, with tight time bounds, inside `OneAtATimeOnTheMainActor`: timers that together pass the tick budget stop with `tooManyTimerTicks`, the fastest accepted timer ticks 100 times a second, and a tick whose closure never ends stops at the step limit.
- `ExamplesTests.swift`: every app in `Examples/` validates, renders and leaves nothing allocated, and each app that fetches shows its own error state when its host is not granted.
- `PathTests.swift`: path, stroke and trim numbers beyond ±1e9 or not finite trap, numbers at the limit and odd rects draw, and the per-path, per-tree and dash caps trap.
- `CustomShapeTests.swift`: a custom shape draws once per value and rect and again when its value changes, one that runs too long draws nothing and records one failure without stopping the program, and one drawn while an action is paused leaves the action to finish as before.
- `ContentUnavailableNestingTests.swift`: nesting counted through child views, view modifiers and custom styles.
- `ListEditingTests.swift`: list edits, including stale edits that name removed or moved rows.
- `RepresentationGuardTests.swift`: the compiler refuses a direct, mutating or local closure call whose argument lives in other registers than its parameter, a call with more arguments than parameters, and a closure used as a type whose parameters use other registers, so a resolver mismatch cannot reach the VM.
- `SpeculationTests.swift`: nested generic calls, erased and mixed generic views and trailing-closure chains compile 20 deep in time near linear in depth, and closures in overloaded calls stop with `ambiguous` past 7 deep; undoing a probe that made late view specializations, `Hashable` and `Decodable` generic types and a generic function specialization leaves the resolver's tables, struct lists and counts as before; a mixed generic view in a field default resolves each later default once; overload probes cost the same after 20,000 earlier closures; and 5,000 mixed generic view calls and 2,100 field defaults with overloaded calls compile within the budget of their own statement or default.
- `GenericTests.swift`: specialization limits for generic types, functions and mixed generic views, one specialization shared by every use of one data type, and mixed generic views nested 40 deep.

`ImageLoadingTests.swift` loads images through `ProgramSession.loadImage` from the loopback server: a PNG decodes at its pixel size, images beyond the pixel caps, bytes that are not an image and error statuses load nothing, refused hosts and redirects are recorded without a request, and image loads count toward the requests per minute.
