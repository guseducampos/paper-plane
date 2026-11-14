# BindingGenerator

Reads Apple's `.swiftinterface` files for SwiftUICore, SwiftUI and Charts, and writes the engine's API table and bridge. `bindgen` runs it. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `InterfaceReader`: turns interface text into `APIEntry` values.
- `writeAPITable(_:concreteMethods:)`: the table the resolver checks calls against.
- `writeBridge(_:)`: the code that calls real SwiftUI.
- `bindingOutputs(interfaces:)`: all of the above, as the files to write.

## How it works

```mermaid
flowchart LR
    core["SwiftUICore.swiftinterface"] --> reader["InterfaceReader"]
    ui["SwiftUI.swiftinterface"] --> reader
    charts["Charts.swiftinterface"] --> reader
    reader --> entries["APIEntry list"]
    entries --> table["EngineResolve/Generated/SwiftUIAPI.swift"]
    entries --> bridge["EngineSwiftUI/Generated/SwiftUIBridge.swift"]
```

It keeps only `View` modifiers, `Text` methods, initializers of public view types, initializers of non-generic chart content types such as `BarMark`, and `ChartContent` methods that return `some ChartContent`. Each entry records its module, so the resolver can require `import Charts` for Charts APIs. APIs are not listed by hand: an API appears when its declaration can be read. The exceptions are a short safety list:

- `SettingsLink` and `RenameButton` act on the host outside the capability model, and `ShareLink` hands content to the system share sheet, which would let a program send what it read out of the app.
- `SecureField` would let a program collect a password into its own state, and AutoFill could offer saved ones. Secrets belong to the host, so secure entry needs a host capability.
- Modifiers starting with `navigationBar`, `navigationTitle`, `navigationSubtitle`, `presentation`, `searchSuggestions`, `toolbar`, `touchBar`, `keyboardShortcut`, `preferredColorScheme` or `persistentSystemOverlays`, and `interactiveDismissDisabled`, can change the host's window or block a host sheet. An untrusted program must not be able to do that, even though `swiftc` accepts them.
- `HSplitView`, `VSplitView`, `NavigationView`, `NavigationSplitView`, `ContentUnavailableView` and `TabView` hang the main thread when deeply nested. A `TabView` nested 20 deep took 7 seconds to draw, and 30 deep over a minute.
- `chartXScale`, `chartYScale`, `chartForegroundStyleScale` and `chartSymbolSizeScale` take a `ScaleType` that must suit the plotted data. A mismatch, such as `.date` over numbers, is a fatal error inside Charts, which the API sweep found.
- `View.lineLimit(_:reservesSpace:)` and `View.lineLimit(_: ClosedRange<Int>)` reserve space for their lower bound, and on a vertical `TextField` a limit of 1e9 lines throws an AppKit layout exception that ends the host. `lineLimit(_: Int?)` reserves nothing and stays.
- `Slider` initializers with `step:` crash SwiftUI in `Normalizing.init(min:max:stride:)` for a step of 0 or less, or larger than the range, and hang it for a step far smaller than the range, so `Slider` is bridged without a step.
- `View.gridCellColumns` crashes SwiftUI inside a `Grid` for a count of 0 or less, and `View.containerRelativeFrame` crashes it inside a `ScrollView` for large counts.

`Image("name")`, `Color("name")` and `Text("key", tableName:)` stay available and read the host bundle's assets and strings. That only displays them, but check it again before programs get network access.

Check new view types against `AGENTS.md` Capabilities when argument types widen. A generator test lists every view type with a callable initializer, so a regeneration that adds or loses one fails until the list is updated after that check. A conformance test runs every callable API that has a number parameter with extreme values, so an API that crashes the host fails it and joins this list.

- **Availability:** an API must exist on macOS 14.0, the package minimum, and must not have a real deprecation. Apple's placeholder `deprecated: 100000.0` does not count. `anyAppleOS` declarations are skipped because they are newer than that minimum.
- **Values:** static properties and payload-free enum cases whose type is the declaring type become value types, such as `Font.title` and `Edge.Set.horizontal`. A parameter of such a type takes an index into a generated switch. A `ShapeStyle` parameter accepts every static style declared in `extension ShapeStyle where Self == X`, such as `.red`, `.secondary`, `.tint` and `.ultraThinMaterial`, each built as its own type `X` and passed as `AnyShapeStyle`, and every `Color` static written as `Color.name`. `.secondary` and `Color.secondary` are different styles, the first relative to the surrounding foreground style, so they are separate entries. The API table also gets `swiftUIShapeStyleTypes`, each implicit style's type, so the resolver can find the common type of a ternary's branches. A style name declared for two types is left out. A `ShapeStyle` generic that must also be `Hashable`, as in `Color.init<T>(_:)`, accepts only the colors, because only `Color` satisfies it. An optional `ShapeStyle` generic, as in `tint<S>(_: S?)`, accepts only `Color.name`, because Swift does not find implicit style members through an optional, so `.tint(.secondary)` reaches the disfavored `tint(_: Color?)` overload as `Color.secondary`. Treating it otherwise once let a hierarchical tint make SwiftUI resolve the tint through itself until the stack overflowed.
- **Computed values:** static functions and instance methods of `Font`, `Color` and `Angle` that return the same type, and their initializers, such as `.system(size:weight:design:)`, `.title.bold()`, `Color.red.opacity(0.5)`, `Color(red:green:blue:)` and `.degrees(45)`, become entries with a `valueType`, and methods also get `hasReceiver`. `Color`'s view initializers also produce a `Color` value. Each value type gets a generated `valueArgument_T`, which takes either a static member's index or a value node built by one of these entries, and every value parameter goes through it. The style tables build `Color` nodes and wrap them in `AnyShapeStyle` where needed. Other value types are left out until each has its own rendered programs and sweep coverage, because every computed value widens what a program can pass to SwiftUI. The sweep draws each value entry through a `View` modifier that takes its type, preferring ones that draw it visibly: `foregroundColor` for colors, `rotationEffect` for angles and `font` for fonts.
- **Shapes:** a non-generic struct that conforms to `Shape` or `InsettableShape`, directly or in an extension, is a view type, so `Circle()` and `RoundedRectangle(cornerRadius: 8)` work as views. Methods in `extension Shape` and `extension InsettableShape` that return a view, `some View` or one of the shape view types such as `_ShapeView`, become entries with owner `Shape` or `InsettableShape`. Each one's bridge switches over the concrete shape node it is called on, as Swift would see the type, so `strokeBorder` gets an `InsettableShape`. A generic parameter that must be a `Shape`, or `some Shape`, becomes a `.shape` parameter, which the bridge passes as an `AnyShape`. `swiftUIShapeTypes` in the API table lists each shape and whether it is insettable. A style parameter's `.foreground`-like default is written `AnyShapeStyle(.foreground)`, which Swift resolves through the generic as the original would.
- **Actions:** a `() -> Void` parameter of `Button` becomes an action, which the bridge wires to `RenderContext.perform`. Other APIs with actions stay out until each has an interactive program.
- **Bindings:** a `Binding<Bool>` of `Toggle`, `Binding<String>` of `TextField`, `Binding<Double>` of `Slider` and `Binding<Int>` or `Binding<Double>` of `Stepper` becomes a binding, which the bridge builds with `RenderContext.boolBinding`, `stringBinding`, `intBinding` or `doubleBinding`. A `ClosedRange<Int>` or `ClosedRange<Double>` parameter becomes a range, which the bridge reads with `ViewNode.intRange` or `doubleRange`. An API with an action or a binding is dispatched through `RenderContext.control`, so a test can decorate it. Other APIs with bindings, such as `.sheet(isPresented:)`, stay out for the same reason as actions.
- **Charts:** a `@ChartContentBuilder` closure becomes a chart builder, which the bridge fills with `ChartChildren`. A view initializer with a chart builder, `Chart`, is dispatched through `RenderContext.chart`, which applies the host's chart palette. A `PlottableValue<X>` parameter whose `X` is a `Plottable` generic becomes a plottable, recording `X` as its group, because Swift requires every value in one group to have the same type. The bridge opens each group at run time: it switches over `String`, `Int` and `Double` for every group and calls the initializer with those types, so an entry with two groups has nine cases. `PlottableValue<some Plottable>` and extensions of `ChartContent` with a `where` clause stay out.
- **Disfavored overloads:** `@_disfavoredOverload` is recorded, and the resolver ignores those entries when any other overload fits.
- **Same-type extensions:** `where Label == Text` is callable. An initializer in an extension whose same-type requirements all name `Text`, `Image`, `EmptyView` or `Never`, such as `Label where Title == Text, Icon == Image`, `List where SelectionValue == Never` or `ProgressView where CurrentValueLabel == EmptyView`, is callable too, because the requirements fix its generic types. Any other same-type member is kept in the table but not callable, so it can block a match.
- **View types:** a public struct that conforms to `View` in its declaration or in an extension is a view type. The `where` clause of a conditional conformance, such as `extension Section : View where Parent : View, Content : View, Footer : View`, adds its constraints to the type, so `Section`'s builders are view builders. A closure becomes a view builder only when its attribute is `@ViewBuilder` or `@ContentBuilder`, and a chart builder only with `@ChartContentBuilder` or `@ContentBuilder`, so `@TableRowBuilder` and similar closures stay unsupported. An extension that requires one of those view generics to conform to another protocol, such as `extension Section where Content : TableRowContent`, is left out, because the engine's builders only make views, so Swift never picks those initializers for an interpreted program. A type whose initializers are all uncallable is left out of the table, so its name is reported as an unsupported view.
- **Generic numbers:** an initializer or method generic that must be `BinaryFloatingPoint` is specialized to `Double`, and one that must be `Strideable` to both `Int` and `Double`, each a separate entry. The generic and its `Stride` are replaced in every parameter, so `Stepper(value: Binding<V>, in: ClosedRange<V>, step: V.Stride)` becomes an `Int` entry and a `Double` entry. Swift infers the generic from the concrete values the bridge passes, and the resolver picks the entry by the bound state's type.
- **Names:** labels and method names starting with `_` are not callable.
- **Concrete methods:** for each view type except `Text`, the methods declared on it or on protocols it unconditionally conforms to are recorded, unless they return an opaque non-view type. The resolver rejects them on that receiver, because Swift would choose them over the `View` method.
- **`#if`:** only the first clause is read, because the interface repeats each declaration for older compilers.
- **Unsupported parameters:** a parameter whose type is not bridged yet is kept in the table, because it can change which overload Swift picks. A builder of something other than views is kept the same way. A name with no callable overload is left out entirely.
- **Defaults:** an unsupported parameter with a default is left out of the generated call, unless a later unlabeled parameter would then bind to the wrong position.

An entry's position in the sorted list is its API number, so the table and the bridge always agree.

## Files

- `InterfaceReader.swift`: reading declarations.
- `CodeWriter.swift`: writing both generated files.
- `BindingOutputs.swift`: input paths, output paths, and the combined result.
