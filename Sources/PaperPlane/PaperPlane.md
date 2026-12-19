# PaperPlane

Use this SwiftPM library to put interpreted SwiftUI in a macOS or iOS app. It exports [Engine](../Engine/Engine.md) and [EngineSwiftUI](../EngineSwiftUI/EngineSwiftUI.md). For programs that only need output or diagnostics, depend on `Engine` alone.

```mermaid
flowchart LR
    host["Your host"] --> library["PaperPlane"]
    library --> engine["Engine · ProgramSession"]
    library --> bridge["EngineSwiftUI · ProgramModel and ProgramView"]
    engine --> vm["EngineVM"]
    bridge --> vm
```

## Embed a view

Add the package dependency and product shown in the [standalone manifest](../../Integration/Standalone/Package.swift), adjusting the path to your checkout. Follow the [build instructions](../../README.md#using-the-interpreter) for SwiftSyntax. Import `PaperPlane` and `SwiftUI` in your host.

```swift
import PaperPlane
import SwiftUI

@MainActor
func mount(_ program: CompiledProgram) -> (ProgramSession, ProgramView)? {
    let session = ProgramSession(program, lazyRows: .onDemand)
    guard let model = session.makeProgramModel() else {
        _ = session.close()
        return nil
    }
    return (session, ProgramView(model: model))
}
```

Compile source with `compileProgram(source:)` or `compileProgram(files:)`. Handle `.rejected` diagnostics before passing a `.compiled` program to the main actor. Create the session once for the lifetime of the screen and retain its view or model across SwiftUI updates. Close the session when discarding or replacing the program. Use `closeAfterTheBatch()` when teardown must wait for an in-flight batch.

`ProgramHosting.swift` implements `makeProgramModel()`. Call it once on a fresh session after configuring any refusal callbacks. It returns `nil` for a missing root, a trapped or closed session, or if either task callback is already installed. Inspect `session.outcome` for the initial rendering result. A successful call connects updates, tasks, timers, shapes, Canvas, image loading and lazy rows. The model retains the session, and the session forwards task events through weak references to the model. Reuse that model for additional views of the same session. Later failures appear on `model.failure`.

The session grants no capabilities or network access by default. Supply `capabilities:` and `network:` at creation only when the host intends to grant them. Use `chrome: .contained` for an inline view that should keep navigation within its own bounds on iOS.

The [standalone counter](../../Integration/Standalone/Sources/ViewHost/main.swift) exercises the public API without a window. The [showcase](../PaperPlaneShowcase/PaperPlaneShowcase.md) demonstrates a full app using the same API.
