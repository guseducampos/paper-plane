# EngineSwiftUI

The bridge stage. It turns a `ViewNode` from the VM into real SwiftUI views. It depends only on `EngineVM`, so it stays free of SwiftSyntax. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `InterpretedView`: a SwiftUI `View` that renders one `ViewNode`.
- `DesignTokens`: the host's fonts, colors and chart palette.
- `ControlIdentity` and `decorateControl`: a test hook that wraps each control, a view with an action or a binding, so a harness can find it on screen. Without it the bridge returns the control unchanged.
- `ProgramModel` and `ProgramView`: a live view that sends actions and binding writes through an async closure from the host and re-renders. Events that arrive while a batch runs are queued and handled in order as the next batch, so the view rebuilds once per batch, as SwiftUI evaluates `body` once per frame. An action, from a button, a tap or long press gesture, or `onSubmit`, that arrives while no batch is running starts its batch with `Task.immediate`, so a quick action finishes inside the event's own run-loop turn and SwiftUI draws it in the same update, as a compiled `@State` change does; an action longer than a slice still pauses at the slice's end and returns to the run loop. Binding writes start on the next turn, because SwiftUI can write a binding while it updates views, where publishing is not allowed. A write queued just before an action, such as the text a field commits when Return submits it, runs in the action's batch, ahead of it, and does not wait for its own turn: run later, the field kept showing its old text and wrote it back after the action had cleared it. `isIdle` says whether anything is still running. It is not published, because a change to it would make SwiftUI walk the whole tree twice per event. A bridged binding shows the latest value written to it until a rebuilt view includes it, so typing during a long rebuild is not lost. It takes closures because `Engine` depends on SwiftSyntax and this target must not.
- Charts: `renderChartContent`, generated, returns `AnyChartContent` for a chart content node. `ChartChildren` and `SpecialChartContent` draw a chart builder's children, a `ForEach` over rows and conditional branches as chart content, the same way `ChildViews` and `SpecialView` do for views. A plottable node holds whether its label is a localized key or a `String`, the label, and an `Int`, `Double` or `String` value, and `node.plottable(_:as:)` turns it into a `PlottableValue`. This part is written by hand because `PlottableValue.value` is a static function, which the generated table does not hold; it uses the `LocalizedStringKey` overload for a literal label and the `StringProtocol` one for a `String`, as Swift picks them.
- `ViewNode.key(_:)`: rebuilds a `LocalizedStringKey` from an interpolation node with a real `LocalizedStringKey.StringInterpolation`, except that a node holding one plain literal, which is how a stored key or resource without interpolation arrives, goes through the literal initializer as in Swift, so `"100% sure"` keeps its percent sign. Otherwise it uses the interpolation type, appending each literal, `Int`, `Double`, described `String` and `specifier:` part through the overload Swift would pick. It is written by hand because the generated table holds view calls, not the interpolation type's methods. A specifier reaches it only after the resolver has checked it, because SwiftUI hands it to a C format function.
- Text parts: a text part, API -12, in an interpolation is drawn with `renderText` and appended to the key as a `Text`, so `key(_:_:)` takes the render context.
- `ViewNode.resource(_:)`: builds a `LocalizedStringResource` from a string or an interpolation node through `String.LocalizationValue.StringInterpolation`, as `key(_:)` builds a `LocalizedStringKey`. It is written by hand for the same reason.
- Value arguments: a generated `valueArgument_T` decodes each value parameter, an `Int` index into the static members or a value node that a generated `valueNode_T` builds by calling the real `Font`, `Color` or `Angle` function, method or initializer. A static value node, API -11, which the engine builds for a static member stored in a variable, goes back through the same static table, so it gets the host's tokens too. Style tables wrap the resulting `Color` in `AnyShapeStyle` where they return one. A computed font built from a text style, such as `.system(.title, design: .rounded)`, does not go through the host's font tokens, while a static member such as `.title`, even as the receiver of `.bold()`, does.
- Newer APIs: a generated function for an API introduced after macOS 26.0 is marked `@available`, and its `switch` case reaches it through `if #available`, falling back to an empty view, an empty text or a plain rectangle. The fallback never draws, because the resolver rejects such an API on a system that lacks it and `compileProgram` never compiles for a system newer than the running one.
- Color views: `SpecialView` draws a color view node, API -9, as the `Color` its value argument decodes to. It is written by hand because `Color.blue` as a view is a static member, not a call the generated table holds, and routing it through `Color.init<T>(_:)` would accept only the colors that the `ShapeStyle` extension declares, not `Color.primary` or `Color.accentColor`. Its `Color.clear` fallback is unreachable, because the resolver only builds the node from a resolved color.
- Shapes: a shape method such as `fill` or `strokeBorder` rebuilds its receiver from the node as the concrete shape, with a generated `shape<N>` helper per shape initializer, and calls the method on it, because `renderView` returns `AnyView`, which is not a `Shape`. `shapeArgument` builds an `AnyShape` for a shape parameter such as `clipShape(_:)`.
- Styles: `StyleValues.swift` holds `node.colors(_:_:)`, which decodes a `[Color]` argument, and `specialStyle`, which draws a color gradient node, API -13, as `color.gradient`. It is written by hand because `gradient` is a property of `Color` that returns another type, which the generated table does not hold.
- `SandboxedContent`: discards URL opens for everything inside it. Without a handler it uses one shared `OpenURLAction`, because a new one on each update counts as an environment change for the whole tree.
- `ViewNode.sharingUnchangedParts(of:)`: merges a new tree with the old one, reusing every unchanged subtree's storage. The result equals the new tree. `ForEach` rows are matched by id, so inserting a row keeps the rows after it shared.

## How it works

```mermaid
flowchart LR
    node["ViewNode"] --> view["InterpretedView"]
    view --> render["renderView, generated"]
    render --> swiftui["Real SwiftUI call chosen by API number"]
    swiftui --> children["ChildViews for view builder content"]
    tokens["DesignTokens"] --> render
```

`SpecialView` draws conditional nodes as a real `if`/`else`, so the two branches keep separate SwiftUI identities, and `ForEach` nodes as a real `ForEach` keyed by each row's id. `renderView` and `renderText` are generated by `bindgen`, and each has one case per callable API, which calls that API's own function so the recursive frame stays small. Do not edit them by hand. `renderText` exists because `Text` methods return `Text` rather than `some View`, and `renderImage` because `Image` methods return `Image`.

Generated views pass through `AnyView`, which is simpler than a type with hundreds of cases. Its effect on SwiftUI identity has not been tested below the root view.

`InterpretedView` wraps everything in `SandboxedContent`, which discards `openURL` actions, so a Markdown link in `Text` cannot open anything. Opening a URL has to go through a capability.

Fonts and colors go through `DesignTokens`, so a host can pass its brand to `InterpretedView` and a generated program stays brand-neutral. A token replaces the SDK value of the same name, such as `title` or `red`, and a missing token leaves that value unchanged. `chartPalette` colors chart series, such as those from `foregroundStyle(by:)`: every `Chart` goes through `RenderContext.chart`, which applies `chartForegroundStyleScale(range:)` when the palette is not empty, and leaves the chart unchanged otherwise. A mark with an explicit `foregroundStyle` color keeps it.

SwiftUI still does all layout and drawing. After each batch, `ProgramModel` merges the new tree with the old one and publishes it only if something changed. Each child is a `NodeView`, whose fields are `Equatable`, so SwiftUI compares them with `==`. A shared subtree compares equal in constant time, because arrays with the same storage are equal without a walk, so SwiftUI skips its `body`. Do not wrap children in `.equatable()`: `EquatableView` hides a child's structure from its container, which changed `Grid` rows and empty children in rendered programs. Two render contexts are equal when they come from the same owner, the `ProgramModel` for `ProgramView` and a fresh object for each `InterpretedView` built by hand, have the same epoch, and have equal design tokens. `decorateControl` is not compared, so a host must not change it for one model.

A bridged control can show a value its node no longer holds: typed text that a later action in the same batch reset, or a write the program ignored. The node then equals the old one, so SwiftUI would skip the control and keep showing the typed text. When a batch settles a write whose value differs from the bound value in the published tree, `ProgramModel` bumps its published `epoch`, which makes every context unequal and redraws the whole tree once. Ordinary typing, where the program keeps what was typed, does not bump it.

## Files

- `InterpretedView.swift`: the hand-written entry point, `DesignTokens`, `SandboxedContent` and `ChildViews`.
- `NodeSharing.swift`: reusing unchanged subtrees between renders.
- `StyleValues.swift`: `[Color]` arguments and the color gradient style.
- `ChartContent.swift`: hand-written chart content: plottable values, `ChartChildren` and `SpecialChartContent`.
- `Generated/SwiftUIBridge.swift`: generated calls into SwiftUI.
