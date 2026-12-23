# Engine

Import `Engine` to validate or run Swift without linking a UI framework. Start with the [headless example](../../README.md#run-a-program). For interactive views, [PaperPlane](../PaperPlane/PaperPlane.md) supplies the SwiftUI bridge and connects it to a session.

`Engine` also re-exports `Diagnostic`, `DiagnosticCode`, `SourceFile`, `SourceMap`, `ResourceLimits`, `ViewNode`, `ViewArgument` and `ProgramEvent`.

## Compile a program

Use `compileProgram(source:)` for a string or `compileProgram(files:)` for an array of `SourceFile` values. A `.compiled` result holds a reusable `CompiledProgram`. A `.rejected` result holds diagnostics with file and source positions.

- **Modules.** Files with a common `module` name form a module. Other modules import its public declarations. Supply a `PackageResourceSet` through `resources:` for files that use `bundle: .module`. Only the owning module can access its resources. The compiled program carries these resources into the session and model.
- **Availability.** The default target is the current platform and system version. On that platform, a newer requested version is capped at the running version. When you pass another platform via `platform:`, the compiler uses its newest known bindings unless you specify `system:`. Use cross-platform compilation for validation only.
- **Measurements.** `compileProgramTimed` reports parse, resolve and emission times. The compiler thread's CPU time includes cleanup. See [benchmark definitions](../../Benchmarks/Benchmarks.md#what-each-metric-measures).

## Stream source

Create one `StreamingCompiler` per stream. You can preload library files and resources. Pass source chunks to `append(_:)` in order. The scanner avoids reparsing chunks inside a declaration.

| Result | What the host should do |
|---|---|
| `.unchanged` | Keep the current preview. No new complete prefix is available. |
| `.progress` | Check the declared names and provisional diagnostics. A complete `ContentView` may depend on a later declaration. |
| `.ready` | The prefix compiled and includes a complete `ContentView`. Replace the previous preview if you want to show this revision. |
| `.failed` | Report the diagnostics and stop feeding this stream. |

Call `finish()` at the end of the stream to check the entire source. Handle a rejection even if an earlier preview worked. When the last ready result covered the whole input, `finish()` can reuse the same program. Keep that session to preserve state.

For a progressive preview, record `progress.totalBytes` when you mount a ready result with no incomplete tail. Clear that record when mounting a partial result. If the final source has a different byte count, close the previous session before mounting the final program. For a single final render, wait for `finish()` before mounting anything.

## Run without a window

| API | Result |
|---|---|
| `runProgram(source:)` or `runProgram(files:)` | Compiles and runs the input. Read `RunResult.output` and switch on `outcome` for completion, rejection or a trap. |
| `execute(_:)` | Runs a compiled program in a fresh VM. Runs share no mutable program state. |
| `evaluateRootView(_:)` | Builds `ContentView().body` once. The result includes a `ViewOutcome` and allocation report. |
| `measureLeaks(source:)` | Reports allocations remaining after the run. |

Use `limits:` to bound work and `stepQuantum:` to control how often the VM pauses. When top-level code awaits, the headless scheduler advances a virtual clock and wakes sleeping tasks in deadline order. Execution ends when top-level code ends.

## Manage a session

A `ProgramSession` builds the root view and keeps program state alive between events. Set `chrome:` before the first render. The [inline card](../PaperPlane/PaperPlane.md#manage-the-session) connects the session to a model on the main actor.

### Failure and teardown

Read `session.failure` before closing. A trap in an action, task, callback, binding write or render produces a `ProgramFailure` with the reason, source position and diagnostic text. Cancelling a task alone does not produce a failure.

`close()` replaces the outcome with a closed-session trap whose cause is nil. A running batch stops at the next rest, so its allocations may still appear in the report. Use `closeAfterTheBatch()` to wait for release before measuring leaks. `isHandlingABatch` indicates work in flight.

### Events and updates

Use `makeProgramModel()` for a windowed host. It connects `updates`, `taskReady` and `taskFinished` to the same model. A custom host must route task wakes to the same queue as UI events. Otherwise the session can render an open update without the model publishing it.

| Operation | Behavior |
|---|---|
| `updates.run(_:)` | Runs a batch of `ProgramEvent` values in order. It tracks writes across batches, leaves the update open and reports changes, animation groups or a stop. A `.busy` result leaves all events with the caller for retry. |
| `updates.renderInPlace()` | Renders within the current time slice. Returns `.paused` when the remaining budget runs out. |
| `updates.render()` | Continues in slices. Returns `.nothingPending` if an in-place render finished the work while this call rested. |
| `handle(_:)` | Runs a windowless batch on the main actor and renders immediately after the batch. |
| `perform(action:)` and `write(binding:_:)` | Synchronous operations for tools and tests. They finish an open update first. Queue events while a batch is running, since reentrant calls return the current outcome without applying the event. |

`hasPendingUpdate` indicates an open update. `rootViewRenders` counts root renders. With no open update, a batch containing only binding writes of unchanged values returns `.unchanged` before bookkeeping.

### Transactions and identity

Batches in one update share animation groups and retained actions, and each update rebuilds once per group. Internally, the session calls `Machine.takeIntermediateViewResult()` to capture an earlier tree. `updates.renderInPlace()` and `updates.render()` return those trees in `RenderedUpdate.publication`; windowless callers read them with `takePublication()`. An intermediate presentation that conflicts with the final tree stops the program with `presentationChangedWithinAnAction`. A host write immediately following an event inherits the transaction of an animated binding commit.

An `actionGroup` runs only if all its actions still exist. A `listEdit` checks the commit action and every referenced row. It preserves an offset if the key still matches, otherwise it takes the first unused matching row. If any row disappeared, the whole edit is skipped. See [ListEdits.swift](ListEdits.swift).

With native navigation, `dismiss()` at or above the first state-driven screen records a request for the host. `takeNativeDismissRequests()` drains these requests. A system action preserves removed views' callbacks so SwiftUI can deliver a later `onDisappear`. See [update ordering](../EngineSwiftUI/EngineSwiftUI.md#update-ordering).

### Scheduling and tasks

Each action and rebuild has a `defaultEventSteps` budget. The main actor checks the clock every 1,000 steps. After about 8 ms of work across batches, it rests for 1 ms. A batch does not rest after its last event, so the model can request a SwiftUI pass in the same main-queue job. A run-loop observer resets the count after the main thread has actually slept. A queued task alone does not reset it.

`startPendingTasks()` schedules tasks created before the host was ready and starts the program's timers. The bridge sends a `ProgramEvent.startTask(action:token:)` event to start a view task. Each task runs until it finishes, traps or sleeps. A wake produces a `resumeTask` event delivered through `taskReady`, or handled by the session when no host queue is attached.

A `ProgramEvent.cancelTask(token:)` event wakes a sleeping task without delay. `taskFinished` releases the bridge's waiting task. Starting a view task with 256 tasks already alive stops the program with `tooManyTasks`. An unsupported suspension outside a task stops it with `suspendedOutsideATask`. Closing cancels wakes and finishes outstanding tokens.

### Timers and clocks

`HostClock` uses the main dispatch queue and real time. For tests, advance `ManualClock` explicitly. Its date is `ManualClock.startDate` (14 November 2023) plus elapsed time.

After each batch, [Timers.swift](Timers.swift) updates each connection from the latest render. Each timer schedules one wake at the next multiple of its interval. The engine delivers one `timerTick` and waits for the batch to end before scheduling again. A late tick skips missed intervals and keeps the original phase.

The receiver gets `clock.date` and the event's step budget. More than 250 ticks across timers in one second stops the program with `tooManyTimerTicks`. Cancelling the upstream connection suppresses even an already queued tick. A trap or session close cancels all timer wakes. Running timers count toward `liveTaskCount`, so a harness waiting for zero live tasks needs a program that stops its timers.

## How it works

```mermaid
sequenceDiagram
    participant Host
    participant Engine
    participant Compiler as Compile thread
    participant Machine
    Host->>Engine: runProgram(source)
    Engine->>Compiler: parse, resolve, compile
    Compiler-->>Engine: Program or diagnostics
    alt rejected
        Engine-->>Host: rejected(diagnostics)
    else compiled
        loop until finished
            Engine->>Machine: run(stepQuantum)
            Machine-->>Engine: paused, completed or trapped
        end
        Engine-->>Host: output and outcome
    end
```

Compilation runs on a pool of reusable worker threads with 256 MB stacks (one for sequential callers, growing lazily up to the active core count under concurrent compiles), and each caller waits for its job. The parse of each streamed chunk runs there too. SwiftSyntax and the resolver are recursive, and every thread except the main thread gets a 512 KiB stack by default, so this keeps deep but valid input from overflowing without paying to create a thread per compile. The depth limits in earlier stages still apply.

`CompiledProgram` can be run many times. A `Machine` is created per run, so runs do not share state.

Trap positions come back from the VM as UTF-8 offsets, and this target turns them into line numbers using the `SourceMap` kept in `CompiledProgram`.

## Network

`NetworkPolicy` lists the allowed hosts, an exact host or `*.domain` for its subdomains, with `NetworkLimits`; `.none`, the default, grants nothing. `NetworkTransport` is the protocol the engine sends requests through, and `NetworkAccess` pairs a policy with a transport for `ProgramSession(_:network:)`, `execute(_:network:)` and `runProgram(source:network:)`. A session creates a `URLSessionTransport` when `transport` is `nil`; `execute` and `runProgram` require an explicit transport. `ProgramSession.networkRefusals` and `networkRefused`, and `RunResult.networkRefusals`, report each refused request as a `NetworkRefusal` with the URL, its host and a `NetworkRefusalReason`. `CompiledProgram.networkWarnings(for:)` lists every literal `URL(string:)` the policy would refuse, with its line and column.

```mermaid
sequenceDiagram
    participant Task as Program task
    participant Session as ProgramSession
    participant Policy as NetworkPolicy
    participant Transport as NetworkTransport
    Task->>Session: suspends with a request record
    Session->>Policy: URL, method, headers, body, rate
    alt refused
        Session-->>Task: URLError(.cannotConnectToHost) and a NetworkRefusal
    else allowed
        Session->>Transport: send, at most 6 at once, the rest wait
        Transport->>Policy: every redirect target
        Transport-->>Session: response on its own queue
        Session-->>Task: resumeTask on the main queue
    end
```

A request is a suspension like `Task.sleep`: the VM records the request and the task suspends, so the main thread never waits. The policy check runs in the session before the transport is called, and the transport asks the same policy about every redirect through a closure the session passes, so an installed transport cannot widen the policy. The policy parses with `URLComponents`, refuses a URL whose host `URL(string:)` reads differently, and matches the parsed host exactly, never a substring of the URL, so `https://api.example.com.evil.net`, `https://evil.net/?api.example.com`, `https://api.example.com@evil.net` and `https://evil.net#api.example.com` are refused. Hosts must be ASCII: an internationalized host is matched only in its punycode form, which the host lists, and a host with percent escapes is refused. Methods are `GET`, `POST`, `PUT`, `PATCH`, `DELETE` and `HEAD`. A header name must be an RFC 9110 token and a value must hold no carriage return, line feed or NUL. Programs may set ordinary headers, including `Authorization`, because a public API key is the program's own data and the session carries no credentials of the host's; `Host`, `Cookie`, `Cookie2`, `Set-Cookie`, `Connection`, `Content-Length`, `Keep-Alive`, `Transfer-Encoding`, `Upgrade`, `TE`, `Trailer`, `Expect` and any `Proxy-` or `Sec-` header are refused, because the host or the URL loading system owns them. A refused request, refused redirect or rate limit throws `URLError(.cannotConnectToHost)`, the error a `swiftc` build sees for a host it cannot reach.

`URLSessionTransport` makes one ephemeral session per program: no cookie storage, no credential storage, no cache, an empty proxy dictionary, a 15 second timeout for each request and its whole transfer (fractions of a second are kept, so a test can use 500 ms), at most 5 redirects, each checked against the policy before the next connection, with the sixth failing as `URLError(.httpTooManyRedirects)`, client certificate, NTLM and Negotiate challenges cancelled, Basic and Digest challenges answered with no credential so the program gets the 401 response as a `swiftc` build does, server trust left to the system, and a generic `User-Agent: PaperPlane` and `Accept-Language: en` unless the program sets its own, so requests do not carry the host app's name or language. It enforces the response limit, 5 MB, while the body arrives, cancelling the transfer the moment it would pass, so a huge body is never buffered. `NetworkLimits` also caps a request body at 1 MB, 6 requests in flight per program, with the rest waiting in order, and 60 requests a minute, counting each request once when it is admitted, refused ones included, in a session and in `execute` alike. The minute is measured on the real clock everywhere, because the limit protects the network: `execute` skips a `Task.sleep` on its virtual clock, so a `paperplane run` program that sleeps a virtual minute between bursts is still refused past 60 requests in a real minute, where a `swiftc` build would have waited. A session and a run keep the first 100 refusals, with URLs cut to 1,024 bytes, and count the rest in `refusedRequestCount`. `NetworkPolicy(httpLoopbackOrigins:)` lets a host allow plain `http` to an exact loopback address and port, which the engine's own tests use for a server inside the test process; nothing a program writes can add one, and `paperplane` never sets it. Cancelling a task cancels its request; closing the session or a trap cancels every request. The response body is widened to the VM's byte array on the transport's thread, so the main thread only copies it.

`JSONDecoder().decode` written directly in an async function, such as a `.task` closure, becomes a suspension too: the session decodes on a thread of its own while the batch stays open, so no other event, task or `body` runs until the decode ends, as on a `swiftc` build's blocked main actor, and the main thread keeps drawing. The decoded tape is then turned into heap values 20,000 entries at a time between rests. A decode in synchronous code, such as a helper function, still runs in one library call on the main thread.

`execute`, which runs top-level code on a virtual clock, sends a request and waits for its answer on the calling thread, because it has no run loop to return to; a session never waits.

## Capabilities

`CapabilityAccess` holds one access per capability (`location`, `hostData`, `host`), and `.none`, the default, grants nothing. `LocationAccess`, `HostDataAccess`, and `HostAccess` pair grants with host providers (`LocationProvider`, `HostDataProvider`, `HostProvider`) and per-capability limits (`LocationLimits`, `HostDataLimits`, `HostLimits`) for `ProgramSession(_:capabilities:)`, `execute(_:capabilities:)` and `runProgram(source:capabilities:)`. `ProgramSession.capabilityRefusals` and `capabilityRefused`, and `RunResult.capabilityRefusals`, report each refused call as a `CapabilityRefusal` with the capability and a `CapabilityRefusalReason` (including `.payloadTooLarge` for oversized host data or host action payloads). `FixedHostDataProvider` and `RecordingHostProvider` support immediate keyed reads and action recording for hosts and tests. `FixedLocationProvider(fixture:)` answers at once, through `answerAvailableAtOnce()`, from a fixture string in exactly the forms the stub's `LocationFixture.parse` reads, for tests and the conformance harness, `FixedLocationProvider(demoCoordinate:)` also takes a latitude and longitude with an optional accuracy for `paperplane --location`, stamping each answer when it is given, and `CoarseLocationProvider` wraps a provider and rounds what it answers.

```mermaid
sequenceDiagram
    participant Task as Program task
    participant Session as ProgramSession
    participant Ledger as CapabilityLedger
    participant Provider as LocationProvider
    Task->>Session: suspends at Location.current()
    Session->>Ledger: grant, provider, calls in flight, calls this minute
    alt refused
        Session-->>Task: Location.Failure.denied or .unavailable, and a CapabilityRefusal
    else admitted
        Session->>Provider: currentLocation() in a detached task
        Provider-->>Session: fix or error, on any thread
        Session-->>Task: resumeTask on the main actor
    end
```

`Location.current()` is a suspension like a network request: the VM records the call, the task suspends, and the session asks the provider in a detached task, so the provider runs on the cooperative pool and may answer on any thread; the answer hops to the main actor and resumes the task as a `resumeTask` event, so the fix lands in program state inside a batch. Without a grant the program gets `Location.Failure.denied` and the provider is never asked; with a grant and no provider it is denied too, with the reason `noProvider`. `LocationLimits` allows 4 calls in flight and 10 calls a minute per session, measured on the real clock like the network's; a call past either gets `.unavailable` and a refusal, without asking the provider. A provider that does not answer within `timeout`, 30 seconds on the session's clock, is cancelled and the call gets `.unavailable`. `LocationFailure.denied` from the provider becomes `.denied`, and every other error, including the provider's own `CancellationError`, becomes `.unavailable`, so a provider's error text never reaches the program. A fix whose latitude is not finite within ±90, whose longitude is not within ±180, whose accuracy is negative or not finite, or whose timestamp is not finite within 1e11 seconds of 1970 becomes `.unavailable`, so a bad provider cannot hand the VM a value SwiftUI might crash on. Cancelling the task cancels the provider's task and the program gets `CancellationError`, as a `swiftc` build's stub does; an answer that arrives after the task was cancelled, after the timeout or after the session closed is dropped, and the session holds the provider's task, never the reverse, so a session with a call in flight is still released. A program already cancelled when it calls gets `CancellationError` without asking. The session keeps the first 100 refusals and counts the rest in `refusedCapabilityCount`, as `RunResult` does for `execute`. A session released without `close()` cancels its location and network flights and wakes in `deinit`, so a provider waiting forever is cancelled and no transport task outlives the session; before round 45's review a released session left both running until they answered. `deinit` runs on whichever thread drops the last reference, not necessarily the main thread, so everything it touches is safe from any thread: cancelling a Swift `Task`, a `DispatchWorkItem`, a `URLSessionTask` or a stub transport's request, resolving an `ImageSlotWaiter`, and invalidating the default `URLSessionTransport`, which reads and clears its session under its lock. `ManualClock`'s wakes, used only by tests, keep their cancelled flag under a lock for the same reason.

Cancellation follows the stub's order, which yields, then checks for cancellation, then answers. An answer given at once, through `answerAvailableAtOnce()` or the waiting call of `execute`, and every refusal, are stored with `answerLocationRequestAtOnce` and count as arriving at the task's own turn, after the cancellation check, so a cancel that lands before that turn throws `CancellationError`, as in a `swiftc` build. An answer a provider returns later is stored with `completeLocationRequest` and counts as arrived when stored, so a cancel handled after it does not undo it, as a real API's returned value is not undone. A provider that can answer without waiting, as `FixedLocationProvider` can for a fix or a failure, says so through `answerAvailableAtOnce()`, whose default is `nil`. The session then completes the call at once and resumes the task through a wake on its clock with no delay, the same queue a `Task.yield()` resumes through, so the task resumes after exactly one turn, in the order the tasks suspended, as the stub's single yield orders it in a `swiftc` build. Every other provider answers through the detached task, at a time no program may depend on, as with any real provider.

`execute` asks the provider and waits on the calling thread, like a network request there, at most `timeout`; once one wait has timed out, every later call in the same run fails at once as `.unavailable` with the refusal `providerTimedOut`, and the network path does the same after a stuck request, failing later requests at once with `URLError(.timedOut)`, so a provider or transport that never answers holds the caller for one timeout, not one per call. It runs the provider's task on an executor of its own, a serial dispatch queue, instead of the cooperative pool, because a caller that blocks a pool thread, as concurrent test runs do, could otherwise starve the provider until the timeout. A provider used with `execute` from a pool thread should answer through its own queue rather than `DispatchQueue.global()`, whose threads the blocked pool can starve too.

### Host calls

`Host.call(_:payload:)` sends `Data` to the host and returns the host's reply. `HostProvider.approve(_:)` decides first and returns false by default. `HostProvider.respond(to:)` runs after approval.

```mermaid
sequenceDiagram
    participant Task as Program task
    participant Session as ProgramSession
    participant Provider as HostProvider
    Task->>Session: suspends at Host.call(name, payload)
    Session->>Session: grant, limits, manifest input schema
    Session->>Provider: approve(HostCall), without a timeout
    alt declined
        Session-->>Task: HostFailure.denied
    else approved
        Session->>Provider: respond(to: HostCall), within callTimeout
        Provider-->>Session: Data
        Session->>Session: size and manifest output schema
        Session-->>Task: resumeTask with the reply
    end
```

- Without a manifest every call needs approval. With one, `requiresApproval` decides per action, for `Host.emit` too.
- One approval is open at a time, and 5 a minute (`maximumApprovalsPerMinute`), so a program cannot wear the user down. A call past either limit is refused.
- Cancelling the task or closing the session cancels the provider's task. A call cancelled during approval never runs.
- `callTimeout` is 60 seconds and starts after approval. In `execute`, which waits on the calling thread, one `callTimeout` covers both. A reply over `maximumReplyBytes`, 4 MB, is refused.

`HostData.next(_:)` asks `HostDataProvider.nextData(forKey:after:)`, passing the last value the session delivered for the key. It has no timeout. A session allows 8 waits at once and starts at most one every 100 ms, so an update stream cannot flood the main actor. `HostDataFeed` is a ready provider: `update(_:to:)` stores a value and wakes the waiting programs.

### Host manifest

`HostManifest` describes what the host offers: named `types`, `data` keys and `actions`. Pass it to `compileProgram`, to `StreamingCompiler` and in `CapabilityAccess(manifest:)`.

```json
{
  "types": {
    "Flight": {"type": "object", "properties": {"id": {"type": "string"}, "price": {"type": "integer"}}, "required": ["id", "price"]}
  },
  "data": {"trip": {"$ref": "Flight"}},
  "actions": {
    "search_flights": {
      "description": "Finds flights",
      "input": {"type": "object", "properties": {"maxPrice": {"type": "integer"}}, "required": ["maxPrice"]},
      "output": {"type": "array", "items": {"$ref": "Flight"}},
      "requiresApproval": false
    },
    "book_flight": {
      "input": {"type": "object", "properties": {"flight": {"type": "string"}}, "required": ["flight"]},
      "output": {"type": "object", "properties": {"confirmation": {"type": "string"}}, "required": ["confirmation"]}
    }
  }
}
```

- **Schemas** are a small part of JSON Schema: `object` with `properties` and `required`, or with a schema in `additionalProperties`, `array`, `string` with an optional `enum`, `integer`, `number`, `boolean`, `$ref` to a name in `types`, `nullable`, and `description`. An empty schema accepts anything. Any other keyword throws `HostManifestError`, so a rule the engine would ignore cannot go unnoticed.
- **Kinds of action.** An action with an `output` is used through `Host.call`, one without through `Host.emit`. `requiresApproval` defaults to true.
- **At compile time**, a literal name the manifest lacks is an `unknownName` diagnostic that suggests the closest names. A name built at run time is checked when it is used.
- **At run time**, input with a wrong type, a missing property or an undeclared one is refused before approval. The payload is rewritten as JSON with sorted keys, so `approve` and `respond` receive exactly what was checked. Data and replies are checked before the program sees them. They may hold undeclared properties, so a host can add one without breaking older cards.
- JSON nested over 64 levels, or with a number too large for a `Double`, is refused. So is JSON that is not UTF-8. Without a manifest, `HostCall.input` gives a payload that is not JSON as text, so an approval prompt never hides it.
- A failed check gives the program `.unavailable`. The host gets a `CapabilityRefusal` with `.undeclared(name:)` or `.contractViolation(_:)`, which holds the path and the problem.

### State snapshots

`ProgramSession.stateSnapshot()` returns each visible view's `@State` values as JSON, for a log or a model's next turn. Values Swift can hold but JSON cannot, such as closures and tasks, are listed in `omitted`. A class instance is written as its stored properties. A snapshot stops at 24 levels, 5,000 values or 256 KB of text and sets `isTruncated`. Treat it as program output: it can hold anything the program computed.

The engine never calls CoreLocation: the permission prompt, accuracy and any rounding belong to the host's provider. `paperplane` grants a fixed location only with `--location` or `PAPER_PLANE_LOCATION`, and leaves a real CoreLocation provider to host apps, because a command-line tool has no bundle to ask the user's permission with.

## Files

- `Engine.swift`: all of the above except the clocks.
- `DesignSystemPackage.swift`: `DesignSystemPackage(contentsOf:)`, which loads a `.paperplane` folder: `package.json` (`DesignSystemPackageManifest`: format 1, name, default localization, module names, each a Swift identifier, listed once) and, for each module, every `.swift` file under `Modules/<Name>/Sources` as a `SourceFile` of that module and the resources under `Modules/<Name>/Resources` through `loadModuleResources`, with the manifest's default localization as the development region. It throws `DesignSystemPackageError` for another format, a malformed manifest, a symbolic link anywhere in a module's sources or resources, a folder that leaves the package, more than 448 files or 768 KB of source (so the parser's 512 files and 1 MB leave room for the program), and any resource issue, named by file. The fixed layout keeps every path out of the manifest. `compileProgram(files:packages:)` and `compileProgram(source:named:packages:)` compile a program with packages' files and resources, and reject a module two packages, or a package and the program, both declare; `compileProgram(files:resources:)` rejects one module's resources given twice. The source limits are checked from file sizes before any file is read, and a resources folder is checked to stay inside the package and hold no symbolic link before it is read.
- `PackageResourceLoader.swift`: `loadModuleResources(module:from:)`, which reads a package module's resources without compiling anything: color sets and image sets from every `.xcassets` folder, `.xcstrings` catalogs and `.lproj` folders of `.strings` files. It writes the strings into a real bundle folder under the temporary directory (`PaperPlane-Packages/<module>-<digest>.bundle`, with an `Info.plist` naming the development region), so `Text(key, bundle:)` localizes as SwiftUI does, and returns a `PackageResourceIssue` for every asset it does not read exactly: another asset kind, a namespace folder, a device, gamut, locale or high-contrast variant, a color space other than sRGB and Display P3, components outside 0 to 1, vector, localized or dark images, a missing file, an image file that does not decode completely, holds several images, is rotated or is larger than 4096 by 4096 pixels, a second asset of one name, and plural or device variations in a string catalog.
- `StreamingCompiler.swift`: progressive declaration-granularity streaming compilation (`StreamingCompiler`, `StreamingProgress`, `StreamingStep`).
- `Clocks.swift`: the clocks and the virtual scheduler of `execute`.
- `Timers.swift`: the session's timer connections, their wakes, ticks and budget.
- `Network.swift`: the policy, limits, refusals, the transport protocol and `URLSessionTransport`.
- `Capabilities.swift`: `CapabilityAccess`, `CapabilityRefusal` and the per-session ledger of grants, calls in flight and calls per minute.
- `HostCapabilities.swift`: `HostDataProvider`, `HostProvider`, their fixed and recording providers, grants and limits.
- `HostCalls.swift`: `HostCall`, input checks, approval and the session and `execute` paths of every `Host` action.
- `HostDataRequests.swift`: the session and `execute` paths of `HostData`.
- `HostDataFeed.swift`: a data provider the host updates.
- `HostManifest.swift`, `HostSchema.swift`: the manifest, its JSON form and the checks against it.
- `HostFixtures.swift`: the host fixtures of a conformance program.
- `StateSnapshots.swift`: `ProgramSession.stateSnapshot()`.
- `Location.swift`: `LocationProvider`, `LocationAccess`, `LocationLimits`, the fixed and coarse providers, the check on a provider's fix, the session's calls and their timeout, and the waiting call of `execute`.
- `ImageLoading.swift`: `ProgramSession.loadImage`, the image loads behind `AsyncImage`.
- `LazyRows.swift`: `LazyRowMode` (`ProgramSession(lazyRows:)`, `.eager` unless the host will ask for rows), `ProgramSession.lazyRowHandlers`, `leaseLazyRow`, `releaseLazyRow`, `buildLazyRow`, `splicingLazyRows(into:)` and `lazyRowTurnLimits`. The handlers carry the session's `owner`, a number no other session shares, so a lease can tell a new session from its own. A row is built only while the session is rendered, not closed and not handling a batch; a request during a batch is deferred until it ends (and noted, so the model retries on the next turn). One main-thread turn gets `maximumLazyRowStepsPerTurn`, 16,000 steps, and `lazyRowBuildTimePerTurn`, 4 ms of row building measured on the continuous clock: the first row of a turn runs with all 16,000 steps (`maximumLazyRowSteps`), a later row with what is left, and every row also stops once the turn has spent its 4 ms, checked every 1,000 steps (`lazyRowTimeCheckSteps`), because one step can hide long library work. A first row that runs out of steps or time is marked as needing a batch (`.waitingForABatch`, never tried on demand again while leased), which the model runs as a `renderLazyRows` event; a later row that runs out is discarded and deferred to the next turn (and marked deferred); and no row starts once either budget is spent. A row stopped by the clock is built later from the same state by the same code, and rows have no side effects, so a slow turn changes only which turn a row appears in; `.stepsOnly` limits, which the interactive conformance harness uses, never stop a row by the clock. A `renderLazyRows` batch with no other event rests once, so the turn that asked for it reaches the screen, then builds every row waiting for a batch and every deferred row beside them in slices under the event budget, without running other code or rendering the tree, skipping a row whose holders all left or whose lease ended while it rested and discarding a row whose lease ended while it ran, and notes them so the model retries the placeholders, which then get the rows built since the render without running them again; a batch whose events changed state (an action or a task ran, or a binding was written) renders instead, which builds the leased rows with the tree. A request that sizes its site (`LazyRowRequest.sizesItsSite`, sent while the bridge has measured no row of the site) may start once a turn even when the turn is spent and runs with `sizingSteps`, 200,000 (`maximumLazyRowSizingSteps`), checking the clock only after its normal allowance, until the turn has spent `sizingTime`, 12 ms (`lazyRowSizingTimePerTurn`), so SwiftUI first measures that row at its real size; past that it waits for a batch. A step took 7.5 ns in a counting loop and 490 ns in a loop iteration building three interpolated strings, in a release build on an M1 Pro, so the slowest measured turn, one 15,000-step row of that kind, built in 7.3 to 8.9 ms (`ui-lazy-expensive-rows.swift`). `LazyRowTurnLimits.stepsOnly` drops the time budget, for tests that assert on steps, and `.unlimited` drops both and gives a row the event budget, which `drawSettled` uses so a snapshot draws every visible row. Any other trap in a row stops the program with that trap, as for a custom shape. A release outside a batch frees the row's actions, bindings and identities at once and its view state in one pass on the next turn. A release during a batch drops the lease at once and keeps the rest until the batch ends: a batch that renders frees it with its render, and one that renders nothing, such as a `renderLazyRows` batch, frees it when it ends and sweeps the view state on the next turn. `takeLazyRowStatistics` reports requests, builds, deferrals, the longest turn and the longest row since the last call, which `paperplane time` prints per step.
- `ShapeDrawing.swift`: `ProgramSession.shapePath(action:fingerprint:in:)` and `ProgramSession.canvasDrawing(action:fingerprint:size:)`, which run a custom shape's `path(in:)` or a `Canvas` renderer in the VM only for an `(action, fingerprint, rect/size)` it has not drawn. The caches hold at most `maximumCachedShapeNumbers`, 1,280,000 numbers, and 4,096 results, and drop the least recently used half when they pass either. All the `path(in:)` and `Canvas` calls of one layout pass, one turn of the main run loop, share `maximumShapeStepsPerPass`, 2,000,000 steps, and `maximumDrawnPathNumbers` of results; past either the program stops with `shapesTooSlow` or `pathTooLarge`. Any trap stops the program with that trap, as a `swiftc` build would crash: outside a batch at once, inside one when its current slice ends, and `ProgramModel` picks the failure up on the next turn of the main queue and shows its failure notice. A rect or size SwiftUI chooses that is not finite within ±1e9 draws nothing. Nothing is drawn once the program has stopped. `evaluateRootView(_:drawing:)` keeps the session open while a snapshot draws and reads the output and outcome after drawing.

`Settings.swift` declares `ProgramSettingsStore`, which a host passes to `ProgramSession(settings:)` to keep `@AppStorage` values for one program, and `InMemorySettingsStore`. The session loads the store's values before the program runs and, after setting up and after each batch, stores only the values that changed from what the store held or from the program's default; a `String` over `maximumStoredSettingBytes` is left out and recorded in `settingsFailures`, once per key with its latest size, so a program that keeps an oversized value cannot grow the list. Without a store, values live as long as the session.

`ImageLoading.swift` gives `ProgramSession.loadImage(_:)`, which the bridge's `AsyncImage` calls: the URL goes through the same ledger as the program's requests, so the policy, the requests per minute and the refusal records apply, then through the session's transport with its limits, never SwiftUI's loader. Image loads and the program's requests share one count of `maximumConcurrentRequests` at once; a load waiting for a slot ends when its task is cancelled, and a cancelled load frees its slot at once, even if the transport never answers. The body is decoded on the transport's thread with ImageIO by `decodedProgramImage` in `EngineVM`, which refuses images wider or taller than 4,096 pixels or over 16,777,216 pixels and decodes the rest at once, so the main thread only draws. Each decoded image is charged its width times height times 4 bytes, or 8 for a source with more than 8 bits per component, such as a 16-bit PNG, to the session's `DecodedImageBudget`, `maximumDecodedImageBytes` (64 MB) in all, before decoding; past the budget the load fails, a decode that still holds more bits per pixel than it was charged for is refused, and the charge returns when the view holding the image leaves the tree. A refusal, an error status, bytes that are not an image or a cancelled load give `nil`, and the view shows its placeholder.
