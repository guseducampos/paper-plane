# PaperPlaneShowcase

Use the demo host to run interpreted programs, edit their source and inspect requests to the host. The app uses the same [PaperPlane library](../PaperPlane/PaperPlane.md) as the standalone counter. The editor, catalog, grants and metrics belong to the app.

## Run the app

From a checkout, run `swift run PaperPlaneShowcase` on macOS. For the iPhone simulator, follow the [simulator setup](../../Docs/Development.md#ios-simulator) and run `Scripts/run-showcase-ios.sh`.

Select a demo in the sidebar. On macOS, switch between the full window and an inline card. Use the inspector to edit the program, replay streamed input or check which host actions the program requested.

| [Metal scenes](Metal3DWorldsDemo.swift) | [Options workbench](EngineChallengeDemos.swift) |
|---|---|
| ![A black hole drawn with a Metal fragment shader](../../assets/showcase/metal-3d-worlds.png) | ![Charts and a payoff curve in the options workbench](../../assets/showcase/quant-workbench.png) |

The **Booking Agent** demo, first under Intelligent UI, shows the whole agent loop. Pick a flight, press Book, and approve or cancel in the panel the app draws outside the card. The gate then updates by itself, and "Ask about baggage" sends the card's state back with the question. Open it directly with `swift run PaperPlaneShowcase --demo booking-agent`.

![The booking card with the app's approval panel](../../assets/showcase/booking-agent.png)

## Find a program

| Source | Examples |
|---|---|
| [BookingAgentDemo.swift](BookingAgentDemo.swift) | Search flights, approve a booking, watch the gate change and ask a follow-up. A scripted model writes the card, so it runs offline. |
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

For a demo with an `AgentScript`, `ShowcaseHost` starts an [agent conversation](../PaperPlaneAgent/PaperPlaneAgent.md) instead of compiling the source directly. The [approval panel](HostApproval.swift) is drawn by the app below the program. It lists the whole input, and Approve works only once the end has been on screen. The inspector logs each decision. Replace `ScriptedAgentModel` with your own `AgentModel` to connect a real model.
