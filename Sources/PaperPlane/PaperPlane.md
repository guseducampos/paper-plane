# PaperPlane

Use this library to render a program in a SwiftUI app on macOS or iOS. It re-exports [Engine](../Engine/Engine.md) and [EngineSwiftUI](../EngineSwiftUI/EngineSwiftUI.md). For validation or output alone, depend on `Engine`.

## Embed a view

1. [Add the package](../../README.md#add-the-package) and select the `PaperPlane` product.
2. Copy [InterpretedCard.swift](../../Integration/Standalone/Sources/ViewHost/InterpretedCard.swift) into your app target. This example defines the host view and owns its session.
3. Display the following view in your app.

```swift
import SwiftUI

struct CounterDemo: View {
    var body: some View {
        InterpretedCard(source: #"""
        import SwiftUI

        struct ContentView: View {
            @State private var count = 0

            var body: some View {
                Button("Count \(count)") { count += 1 }
            }
        }
        """#)
    }
}
```

The button starts at **Count 0**. Press it twice to see **Count 2**. The host compiles the string when the card appears. The interpreted program must provide a `ContentView` that the engine can create without arguments.

The card uses `chrome: .contained` for presentations and `cardSizing: .inlineCard` for clipping. Leave capabilities and network access disabled unless the program needs a specific grant. See [embedding untrusted views](../../SECURITY.md#embedding-untrusted-views).

## Manage the session

[CardSession](../../Integration/Standalone/Sources/ViewHost/InterpretedCard.swift) handles one visible program at a time. Follow the same lifecycle if you write your own host.

1. Compile with `compileProgram(source:)` or `compileProgram(files:)`. Show the diagnostics for a rejected program.
2. On the main actor, create a `ProgramSession` with the compiled program and any [host grants](../Engine/Engine.md#capabilities). Set refusal callbacks before mounting the model.
3. Call `makeProgramModel()` once. Retain the session and model across SwiftUI updates. Reuse the model if several views display the same session.
4. When the source changes, close the previous session and clear its model before loading the replacement. The example starts fresh when the card reappears. If state should survive navigation, keep the session in a longer-lived owner.
5. Call `close()` when discarding the program. Use `closeAfterTheBatch()` if teardown must wait for an active batch to release its objects.

### Handle failures

If `makeProgramModel()` returns nil, inspect `session.outcome` and save `session.failure` **before** calling `close()`. Closing replaces the outcome and clears the failure. A fresh session may have no root view or may have trapped while building it. A closed session or one with task callbacks already installed also refuses a new model.

[ProgramHosting.swift](ProgramHosting.swift) connects updates, tasks, timers, drawing, image loading and lazy rows. The model retains the session. Task callbacks hold weak references to the model. Later failures appear on `model.failure` and `ProgramView` shows a notice by default.

## Verify the example

From a checkout, run `swift run --package-path Integration/Standalone ViewHost`. The [offscreen host](../../Integration/Standalone/Sources/ViewHost/main.swift) checks the counter's output and pixels, verifies that a second model cannot take over, and checks session cleanup. It also exercises a missing root, a failed first render and a rejected replacement. Success prints `Counter reached 2`.

For a full app with editable source and streaming, see [PaperPlaneShowcase](../PaperPlaneShowcase/PaperPlaneShowcase.md).
