# PaperPlaneShowcase

Use the demo host to run interpreted programs, edit their source and inspect requests to the host. The app uses the same [PaperPlane library](../PaperPlane/PaperPlane.md) as the standalone counter. The editor, catalog, grants and metrics belong to the app.

## Run the app

From a checkout, run `swift run PaperPlaneShowcase` on macOS. For the iPhone simulator, follow the [simulator setup](../../Docs/Development.md#ios-simulator) and run `Scripts/run-showcase-ios.sh`.

Select a demo in the sidebar. On macOS, switch between the full window and an inline card. Use the inspector to edit the program, replay streamed input or check which host actions the program requested.

| [Metal scenes](Metal3DWorldsDemo.swift) | [Options workbench](EngineChallengeDemos.swift) |
|---|---|
| ![A black hole drawn with a Metal fragment shader](../../assets/showcase/metal-3d-worlds.png) | ![Charts and a payoff curve in the options workbench](../../assets/showcase/quant-workbench.png) |

## Find a program

| Source | Examples |
|---|---|
| [ShowcaseDemos.swift](ShowcaseDemos.swift) | Stream source, send a travel card action through `Host.emit`, grant location, import components and scroll a lazy list. |
| [IntelligentUIDemos.swift](IntelligentUIDemos.swift) | Explore the bike, scale a recipe, calculate savings, answer a quiz or split a bill. |
| [EngineChallengeDemos.swift](EngineChallengeDemos.swift) | Edit a shader, simulate orbits, explore graph paths or inspect the options workbench. |
| [Metal3DWorldsDemo.swift](Metal3DWorldsDemo.swift) | Move the camera around scenes rendered with `MetalShaderView`. |
| [Example files](../../Examples/Examples.md) | Open standalone programs and check their network requirements. [DemoCatalog.swift](DemoCatalog.swift) selects the files bundled in the demo host. |

## How the host works

```mermaid
flowchart LR
    sidebar["Demo selection"] --> host["ShowcaseHost"]
    host --> session["ProgramSession"]
    session --> view["ProgramView"]
    view --> inspector["Source, events and metrics"]
```

[ShowcaseApp.swift](ShowcaseApp.swift) builds the sidebar and toolbar. [ShowcaseHost.swift](ShowcaseHost.swift) owns the session, model and capability providers. It compiles edits and handles streaming replay. [ShowcaseViews.swift](ShowcaseViews.swift) displays the program and inspector.
