# PaperPlaneShowcase

A native SwiftUI showcase app for macOS and iOS (iPhone simulator) that demonstrates what the Paper Plane interpreter can build and how untrusted, interpreted SwiftUI programs fit naturally inside a host app.

```mermaid
flowchart LR
    sidebar["Sidebar / List<br/>Host-fit demos + Examples"] --> host["ShowcaseHost<br/>compileProgram / StreamingCompiler"]
    host --> session["ProgramSession<br/>Host + HostData + Location"]
    session --> view["ProgramView<br/>Window or Chat Inline Card"]
    view --> inspector["Inspector<br/>Source editor, Host events, Metrics"]
```

The showcase consumes the [PaperPlane library](../PaperPlane/PaperPlane.md) through the same `makeProgramModel()` entry point as an independent host. The demo catalog, editor, grants and metrics live in the app. Neither library depends on them.

## Capabilities demonstrated

- **Host fit (macOS & iPhone):** inline AI chat cards (`ProgramCardSizing.inlineCard`), host-injected local data (`HostData`), host action dispatch (`Host.sendPrompt`, `Host.emit`, `Host.copy`), capability grant/revoke sandboxing (`Location`, `HostData`, `Host`), live `DesignTokens` brand re-skinning, and contained navigation/presentations that never touch the host window.
- **Interpreter features:** multi-file `[SourceFile]` compilation with shared component libraries, declaration-granularity streaming via `StreamingCompiler`, interactive `Canvas` + `DragGesture` + `SpatialTapGesture`, Swift Charts with `.stride(...)` axis marks and `Date?` selection, lazy 10,000-row lists, and real-world apps from `Examples/` (and `Examples/ios/` bundled on iOS).

## Running

```bash
swift run PaperPlaneShowcase
Scripts/run-showcase-ios.sh
```

## Files

- `ShowcaseApp.swift`: macOS `App` entry point, `NavigationSplitView` sidebar, toolbar controls (layout mode, `DesignTokens` theme switcher, streaming replay, reset, inspector).
- `ShowcaseHost.swift`: live `ProgramSession` / `ProgramModel` lifecycle, `HostProvider` / `HostDataProvider` / `LocationProvider` bridges, `StreamingCompiler` replay loop, and live source editing.
- `ShowcaseViews.swift`: detail stage (Window Fill and macOS Chat Thread `.inlineCard` preview) and inspector drawer (Source editor, Host Bridge event log + capability toggles, Metrics).
- `DemoCatalog.swift`: showcase definitions, curated host-fit demos, GPT-6 Intelligent UI section, and loader for `Examples/`.
- `ShowcaseDemos.swift`: embedded Swift/SwiftUI source programs for the macOS/iPhone host-fit demos.
- `EngineChallengeDemos.swift`: high-complexity showcase apps pushing the VM, Metal GPU shaders, multi-file protocols, timers, Canvas, gestures, and Charts (`Metal Shader Studio`, `N-Body Orbit Sandbox`, 2-file `Graph & Pathfinding Studio`, and 3-file `Quant Options Workbench`).
- `Metal3DWorldsDemo.swift`: flagship `3D Metal Worlds` showcase featuring 4 interactive orbital-camera 3D GPU raymarched scenes (`Gargantua Black Hole` gravitational lensing, `3D Mandelbulb Sovereign`, `Solstice Archipelago` reflective ocean & mountains, and `Obsidian Sanctuary` mirror-floored colonnade) compiled on the fly via `MetalShaderView`.
- `IntelligentUIDemos.swift`: embedded Swift/SwiftUI programs matching OpenAI's GPT-6 Intelligent UI showcase (7-speed bike simulator with live spinning crank/spokes and power model, Sunday lamb roast scaler, compound savings calculator, interactive study quiz, and group bill splitter).
