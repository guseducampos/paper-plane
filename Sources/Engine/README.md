# Engine

The public API. A host app imports only this target, which connects the stages. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `compileProgram(source:system:platform:)`: source to a `CompiledProgram`, or diagnostics. `platform` is the platform the program will run on, `TargetPlatform.current` by default, and `system` its version, the current one by default; an API the platform lacks, or introduced after that version, is rejected with a diagnostic. On the running platform, a version newer than the running system counts as the running one, so a compiled program never holds an API the bridge cannot reach. For another platform, used to validate a program for iOS on a Mac, the default version is the newest that platform's bindings know, and such a program is only for checking, never for running here.
- `compileProgramTimed(source:system:platform:)`: the same, with how long parse, resolve and emit took, which `dui bench` reports.
- `execute(_:limits:stepQuantum:)`: runs a `CompiledProgram`. When top-level code awaits, a scheduler on a virtual clock runs the tasks it created and wakes sleeping tasks in the order of their deadlines, and the run ends when top-level code ends, as a `swiftc` build's process exits then.
- `ProgramClock`, `HostClock` and `ManualClock`, in `Clocks.swift`: the clock a session schedules task wake-ups and timer ticks on, with the time since it started, `now`, and the date a timer hands its closure, `date`. `HostClock`, the default, uses the main dispatch queue and the real date; `ManualClock` moves only when a test advances it, and its date is `startDate`, 14 November 2023, plus its `now`.
- `runProgram(source:limits:stepQuantum:)`: both of the above.
- `measureLeaks(source:)`: runs a program and reports what is still allocated.
- `evaluateRootView(_:limits:stepQuantum:)`: returns a `ViewResult` with a `ViewOutcome`. It runs a `CompiledProgram`, then builds `ContentView().body` into a `ViewNode`, and reports what is still allocated.
- `RunResult`, `RunOutcome`, `RuntimeTrap`: what a run returns. A trap carries its message, line, column and `cause`, the `TrapReason`, which is nil only for a closed session; `failure` turns it into a `ProgramFailure`.
- `ProgramSession.failure`: the `ProgramFailure` that stopped the program, a trap in an action, a task, a callback, a binding write or the view tree, or a limit, with the reason, line, column and the diagnostic text agents read; nil while it runs, after a cancelled task, and after `close()`.
- `ProgramSession`: keeps one program alive for a view. It builds the root view, runs button actions and binding writes, and rebuilds the view. Each action and each rebuild gets its own step budget, `defaultEventSteps`. `handle(_:)` is the one a host uses: on the main actor it runs a batch of `ProgramEvent`s in order, then rebuilds once, or, when the batch's changes fall into several animation groups, once per group: it writes back the state each earlier group left, rebuilds with `takeIntermediateViewResult()`, keeps the tree and the group's transaction for `takeIntermediateSteps()`, and then rebuilds the final state, whose transaction `takeTransaction()` returns. The transaction scope is reset before every event, except a host write that directly follows an event, which keeps the scope an animated binding's commit opened. `perform(action:)` and `write(binding:_:)` group the same way. An `actionGroup` runs its actions in order only when every one of them is in the current tree, and is skipped whole otherwise; the bridge sends a list edit, and an alert's action with its close, that way. Program code runs 1,000 steps at a time, so the clock is read often enough that a slice ends close to its budget: at 10,000 steps a loop of `Task.isCancelled` checks took 6 ms per run in a debug build, and slices overran their 8 ms to 25 ms. After about 8 ms of work, counted across events and across batches until the next real rest, it rests 1 ms on a dispatch timer, so the main thread stays free to draw and take input even when the caller is cancelled. Each batch adds a run-loop observer when it ends, replacing the previous one, and a batch that starts after the main thread has slept for at least the length of a rest starts a fresh count. A queued task or a plain run-loop pass is not enough, because both happen between two batches that run back to back, which would give each a full slice with no frame in between. Without that, the time a session sat idle counted as work, so the first batch after any pause rested at its first chance: SwiftUI then drew one frame without the batch's change, which cost `view-tree.swift` a whole extra layout. A call to `handle`, `perform` or `write` while a batch runs does nothing and returns the current outcome, so a host queues events. `close()` makes the outcome a "the session was closed" trap. During a batch it stops the batch at the next rest, and the batch then releases everything. `perform(action:)` and `write(binding:_:)` run synchronously, for tools and tests. Tasks: a task created by program code, a `.task` started by the bridge with `startTask(action:token:)`, or a sleep that ends, becomes a `resumeTask` event delivered through `taskReady`, which a host points at its own queue so tasks run in batches like any event, or, without one, handled by the session itself. A task runs in slices until it ends, traps or sleeps; a sleep schedules a wake on `clock`, and a cancelled task's sleep ends at once, through a wake scheduled with no delay, so a cancelled task that keeps looping returns to the run loop between sleeps instead of holding its batch. A `.task` started while 256 tasks are alive stops the program with `tooManyTasks`. `liveTaskCount` is 0 once the program has stopped. A run that awaits outside a task stops with `suspendedOutsideATask`, so every stop carries a `TrapReason` and a `ProgramFailure`. `cancelTask(token:)` cancels the task a `.task` started, and `taskFinished` tells the host when that task ends, so the bridge's SwiftUI task can return. A trap in a task stops the program like one in an action, and closing the session cancels every wake and finishes every token. `liveTaskCount` says how many tasks are alive, so a harness can wait for a program to settle. `startPendingTasks()` schedules tasks that top-level code created before the host was ready, and starts the program's timers. Timers, in `Timers.swift`: after every batch, and when the host starts the program, the session reads the timer receivers the last render recorded, one per `let` timer of `ContentView`, and keeps one `TimerConnection` per timer: its interval, the clock's `now` when it started, which fixes its phase, and the action of its `onReceive`, which the session takes from every render. Each connection has at most one wake on `clock`, scheduled for the first multiple of the interval after the current time; when it fires, the session delivers a `timerTick` event through `taskReady` like a task's wake, and schedules nothing more until that tick has run and its batch has ended. So a tick that comes late, behind a long action or a busy main thread, fires once and the next one keeps the original phase, as a run loop timer does, and a timer never queues missed ticks. A tick sets the date the closure receives, `clock.date`, and runs the receiver's action with the event's step budget, then the batch rebuilds the screen once. More than `maximumTimerTicksPerSecond`, 250, ticks of all timers within one second of the clock stop the program with `tooManyTimerTicks`. `timer.upstream.connect().cancel()` records the timer as stopped for good, its wake is cancelled, and it never starts again; the session reads the stopped timers when each tick begins as well as after the batch, so a tick already queued behind the cancel does not run. A trap, including one while the screen is rebuilt, `close()` or any stop cancels every timer's wake. No timer exists before the host calls `startPendingTasks()`, so `dui render` and tools that never start the program draw it without ticks. A running timer counts in `liveTaskCount`, as a task that never ends would, so a harness that waits for a program to settle sees that a program with a running timer never does.

- Networking, in `Network.swift`: `NetworkPolicy` lists the allowed hosts, an exact host or `*.domain` for its subdomains, with `NetworkLimits`; `.none`, the default, grants nothing. `NetworkTransport` is the protocol the engine sends requests through, with `URLSessionTransport` as the default, and `NetworkAccess` pairs a policy with a transport for `ProgramSession(_:network:)`, `execute(_:network:)` and `runProgram(source:network:)`. `ProgramSession.networkRefusals` and `networkRefused`, and `RunResult.networkRefusals`, report each refused request as a `NetworkRefusal` with the URL, its host and a `NetworkRefusalReason`. `CompiledProgram.networkWarnings(for:)` lists every literal `URL(string:)` the policy would refuse, with its line and column.

- Capabilities, in `Capabilities.swift` and `Location.swift`: `CapabilityAccess` holds one access per capability, today `location`, and `.none`, the default, grants nothing. `LocationAccess` pairs a grant with the host's `LocationProvider` and `LocationLimits`, for `ProgramSession(_:capabilities:)`, `execute(_:capabilities:)` and `runProgram(source:capabilities:)`. `ProgramSession.capabilityRefusals` and `capabilityRefused`, and `RunResult.capabilityRefusals`, report each refused call as a `CapabilityRefusal` with the capability and a `CapabilityRefusalReason`. `FixedLocationProvider` answers from a fixture string, for tests, the conformance harness and `dui run --location`, and `CoarseLocationProvider` wraps a provider and rounds what it answers.

It also re-exports `Diagnostic`, `DiagnosticCode`, `SourceMap`, `ResourceLimits`, `ViewNode`, `ViewArgument` and `ProgramEvent`.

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

Compilation runs on its own thread with a 256 MB stack, and the caller waits for it. SwiftSyntax and the resolver are recursive, and every thread except the main thread gets a 512 KiB stack by default, so this keeps deep but valid input from overflowing. The depth limits in earlier stages still apply.

`CompiledProgram` can be run many times. A `Machine` is created per run, so runs do not share state.

Trap positions come back from the VM as UTF-8 offsets, and this target turns them into line numbers using the `SourceMap` kept in `CompiledProgram`.

## Network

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

`URLSessionTransport` makes one ephemeral session per program: no cookie storage, no credential storage, no cache, an empty proxy dictionary, a 15 second timeout for each request and its whole transfer (fractions of a second are kept, so a test can use 500 ms), at most 5 redirects, each checked against the policy before the next connection, with the sixth failing as `URLError(.httpTooManyRedirects)`, client certificate, NTLM and Negotiate challenges cancelled, Basic and Digest challenges answered with no credential so the program gets the 401 response as a `swiftc` build does, server trust left to the system, and a generic `User-Agent: DynamicUI` and `Accept-Language: en` unless the program sets its own, so requests do not carry the host app's name or language. It enforces the response limit, 5 MB, while the body arrives, cancelling the transfer the moment it would pass, so a huge body is never buffered. `NetworkLimits` also caps a request body at 1 MB, 6 requests in flight per program, with the rest waiting in order, and 60 requests a minute, counting each request once when it is admitted, refused ones included, in a session and in `execute` alike. The minute is measured on the real clock everywhere, because the limit protects the network: `execute` skips a `Task.sleep` on its virtual clock, so a `dui run` program that sleeps a virtual minute between bursts is still refused past 60 requests in a real minute, where a `swiftc` build would have waited. A session and a run keep the first 100 refusals, with URLs cut to 1,024 bytes, and count the rest in `refusedRequestCount`. `NetworkPolicy(httpLoopbackOrigins:)` lets a host allow plain `http` to an exact loopback address and port, which the engine's own tests use for a server inside the test process; nothing a program writes can add one, and `dui` never sets it. Cancelling a task cancels its request; closing the session or a trap cancels every request. The response body is widened to the VM's byte array on the transport's thread, so the main thread only copies it.

`JSONDecoder().decode` written directly in an async function, such as a `.task` closure, becomes a suspension too: the session decodes on a thread of its own while the batch stays open, so no other event, task or `body` runs until the decode ends, as on a `swiftc` build's blocked main actor, and the main thread keeps drawing. The decoded tape is then turned into heap values 20,000 entries at a time between rests. A decode in synchronous code, such as a helper function, still runs in one library call on the main thread.

`execute`, which runs top-level code on a virtual clock, sends a request and waits for its answer on the calling thread, because it has no run loop to return to; a session never waits.

## Capabilities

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

`Location.current()` is a suspension like a network request: the VM records the call, the task suspends, and the session asks the provider in a detached task, so the provider runs on the cooperative pool and may answer on any thread; the answer hops to the main actor and resumes the task as a `resumeTask` event, so the fix lands in program state inside a batch. Without a grant the program gets `Location.Failure.denied` and the provider is never asked; with a grant and no provider it is denied too, with the reason `noProvider`. `LocationLimits` allows 4 calls in flight and 10 calls a minute per session, measured on the real clock like the network's; a call past either gets `.unavailable` and a refusal, without asking the provider. A provider that does not answer within `timeout`, 30 seconds on the session's clock, is cancelled and the call gets `.unavailable`. `LocationFailure.denied` from the provider becomes `.denied`, and every other error, including the provider's own `CancellationError`, becomes `.unavailable`, so a provider's error text never reaches the program. A fix whose latitude is not finite within ±90, whose longitude is not within ±180, whose accuracy is negative or not finite, or whose timestamp is not finite within 1e11 seconds of 1970 becomes `.unavailable`, so a bad provider cannot hand the VM a value SwiftUI might crash on. Cancelling the task cancels the provider's task and the program gets `CancellationError`, as a `swiftc` build's stub does; an answer that arrives after the task was cancelled, after the timeout or after the session closed is dropped, and the session holds the provider's task, never the reverse, so a session with a call in flight is still released. A program already cancelled when it calls gets `CancellationError` without asking. The session keeps the first 100 refusals and counts the rest in `refusedCapabilityCount`.

`execute` asks the provider and waits on the calling thread, like a network request there. It runs the provider's task on an executor of its own, a serial dispatch queue, instead of the cooperative pool, because a caller that blocks a pool thread, as concurrent test runs do, could otherwise starve the provider until the timeout. A provider used with `execute` from a pool thread should answer through its own queue rather than `DispatchQueue.global()`, whose threads the blocked pool can starve too.

The engine never calls CoreLocation: the permission prompt, accuracy and any rounding belong to the host's provider. `dui` grants a fixed location only with `--location` or `DUI_LOCATION`, and leaves a real CoreLocation provider to host apps, because a command-line tool has no bundle to ask the user's permission with.

## Files

- `Engine.swift`: all of the above except the clocks.
- `Clocks.swift`: the clocks and the virtual scheduler of `execute`.
- `Timers.swift`: the session's timer connections, their wakes, ticks and budget.
- `Network.swift`: the policy, limits, refusals, the transport protocol and `URLSessionTransport`.
- `Capabilities.swift`: `CapabilityAccess`, `CapabilityRefusal` and the per-session ledger of grants, calls in flight and calls per minute.
- `Location.swift`: `LocationProvider`, `LocationAccess`, `LocationLimits`, the fixed and coarse providers, the check on a provider's fix, the session's calls and their timeout, and the waiting call of `execute`.
- `ImageLoading.swift`: `ProgramSession.loadImage`, the image loads behind `AsyncImage`.
- `ShapeDrawing.swift`: `ProgramSession.shapePath(action:fingerprint:in:)`, which runs a custom shape's `path(in:)` in the VM only for a (shape, fingerprint, rect) it has not drawn. The cache holds at most `maximumCachedShapeNumbers`, 1,280,000 numbers, and 4,096 results, and drops the least recently used half when it passes either. All the `path(in:)` calls of one layout pass, one turn of the main run loop, share `maximumShapeStepsPerPass`, 2,000,000 steps, and `maximumDrawnPathNumbers` of results; past either the program stops with `shapesTooSlow` or `pathTooLarge`. Any trap in `path(in:)` stops the program with that trap, as a `swiftc` build would crash: outside a batch at once, inside one when its current slice ends, and `ProgramModel` picks the failure up on the next turn of the main queue and shows its failure notice. A rect SwiftUI chooses that is not finite within ±1e9 draws nothing. Nothing is drawn once the program has stopped. `evaluateRootView(_:drawing:)` keeps the session open while a snapshot draws and reads the output and outcome after drawing.

`Settings.swift` declares `ProgramSettingsStore`, which a host passes to `ProgramSession(settings:)` to keep `@AppStorage` values for one program, and `InMemorySettingsStore`. The session loads the store's values before the program runs and, after setting up and after each batch, stores only the values that changed from what the store held or from the program's default; a `String` over `maximumStoredSettingBytes` is left out and recorded in `settingsFailures`, once per key with its latest size, so a program that keeps an oversized value cannot grow the list. Without a store, values live as long as the session.

`ImageLoading.swift` gives `ProgramSession.loadImage(_:)`, which the bridge's `AsyncImage` calls: the URL goes through the same ledger as the program's requests, so the policy, the requests per minute and the refusal records apply, then through the session's transport with its limits, never SwiftUI's loader. Image loads and the program's requests share one count of `maximumConcurrentRequests` at once; a load waiting for a slot ends when its task is cancelled, and a cancelled load frees its slot at once, even if the transport never answers. The body is decoded on the transport's thread with ImageIO by `decodedProgramImage` in `EngineVM`, which refuses images wider or taller than 4,096 pixels or over 16,777,216 pixels and decodes the rest at once, so the main thread only draws. Each decoded image is charged its width times height times 4 bytes, or 8 for a source with more than 8 bits per component, such as a 16-bit PNG, to the session's `DecodedImageBudget`, `maximumDecodedImageBytes` (64 MB) in all, before decoding; past the budget the load fails, a decode that still holds more bits per pixel than it was charged for is refused, and the charge returns when the view holding the image leaves the tree. A refusal, an error status, bytes that are not an image or a cancelled load give `nil`, and the view shows its placeholder.
