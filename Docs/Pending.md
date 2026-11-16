# Pending

Known gaps that are deliberately left for later. Remove an entry when it is done.

## Safety

- The host-surface safety list in `BindingGenerator` comes from review, not from tests that show each API reaching the host.
- `Image("name")`, `Label(_:image:)`, `Color("name")` and `Text("key", tableName:)` read host assets and strings. Check again before programs get network access.
- `print` and other side effects in view closures are not comparable with `swiftc`. `Menu`, `GroupBox` and `contextMenu` give different output, and nothing rejects this yet.

## Coverage

- Most callable generated APIs have no rendered program.
- The bridge's availability checks use one version number for macOS and iOS. An API introduced at different numbers on the two would need both recorded before an iOS host builds.
- An API newer than the system that is reached only inside an overload probe, such as a newer `Color` or `Font` method, would be rejected with the call's generic message, because probes discard diagnostics. No such API exists in the macOS 27.2 SDK.
- A value or enum case newer than the system is rejected, but `swiftUIValues` still lists it in the choices a diagnostic suggests.
- `AnyView`'s effect on SwiftUI identity is untested below the root view.
- Interactive tests cannot drag a `Slider` or click a `Stepper`, so number bindings are covered by engine tests of the write path and by rendered programs, not by `swiftc` comparisons after a step.
- Interactive clicks do not reach controls inside a `List`, so row identity in `List(items)` is covered only by its shared `ForEach` path.
- Interactive tests type only plain characters. Return, arrow keys, paste and input methods are not exercised.
- Interactive toggle clicks assume the default checkbox style, 7 points from the leading edge, and a control scrolled out of the window cannot be clicked.
- In `swiftc` interactive builds, controls are numbered by when their body first runs, so steps cannot follow a control that replaces another, such as a button swapped by an `if`. Numbering both builds by layout order would lift this.

## Engine

- Two `onChange` observers written one after the other fire in source order, as in `swiftc`, because the bridge applies them as one modifier. With another modifier between them, such as `.onChange(of: a) { }.padding().onChange(of: b) { }`, the outer one fires first, where `swiftc` fires the inner one first.
- An observed `NaN` bumps the change count on every render, and every action re-renders, so its `onChange` keeps firing where `swiftc` fires once. Two fields bound to one `Bool` focus state take focus from each other.
- `onChange(of:)` fires when the engine's count of changes differs between two SwiftUI updates. If a value changes and changes back in two renders that SwiftUI draws as one update, the engine fires where a compiled program would not.
- A callback that changes what it observes, such as `onChange(of: count) { count += 1 }` or an observed `NaN`, keeps running at SwiftUI's pace. The main thread stays free, but the program never becomes idle, and how often it fires is not compared with `swiftc`.
- Removed views' actions are kept until a batch without unattended actions arrives, so an `onDisappear` delivered after a user event that arrived in between is dropped.
- The node numbers -15, -16, -17 and -18 are defined in both the resolver and the bridge, and -18 again in the sweep test.
- `.id(value)` is drawn as a `ForEach` with one row keyed by the value. Modifiers after it apply to that row, as they do to a `ForEach`'s rows; a difference from a real `.id` inside containers that inspect their children, such as `Grid`, is not compared.
- A batch publishes its whole tree in one transaction: the animation of the first `withAnimation` the batch ran, or none. A compiled program animates only the changes made inside `withAnimation`, each with its own animation, so a batch that mixes changes inside and outside it, or nests two animations, animates differently. A `withAnimation` whose closure changes nothing still animates the batch's other changes. Only frames during the animation differ; settled frames match.
- `.transition` draws `AnyTransition` values where Swift picks the generic `Transition` overload, and `.symbolEffect`, `withAnimation(_:completionCriteria:_:completion:)`, `Transaction` and `.transaction` are not supported.
- Interactive and rendered comparisons see only settled frames, so the timing and curve of an animation are not compared with `swiftc`; a live test checks only that an animated batch draws a different first frame from a plain one.
- `@FocusState` takes only `Bool` and optional enums without payloads, and its binding goes only to `.focused`, not to a child view as `FocusState<Value>.Binding`. Each focus site keeps its own `FocusState` in the bridge, so two sites that select the same value, such as two fields with `.focused($flag)`, are not compared with `swiftc`.
- Interactive steps end editing before each image, so a focused field's ring and caret are not compared, only the focus values the program prints and the settled frame. Focus set from `onAppear`, which compiled SwiftUI programs often fail to apply without a delay, is not compared.
- A focus change reaches the program on the next pass of the main run loop, not inside SwiftUI's update as in a compiled program, so a callback that reads the focus state in the same update sees the old value.
- A closure stored in `@State` that captures `self` forms a cycle, as it does in Swift, so its boxes outlive the view. They are charged to the memory limit.
- The tables that track view positions and state grow with the tree, and are not charged to the memory limit. The view tree limit bounds them only after a render.
- A mutating call on `@State`, or through a `@Binding` or a projection, whose callback reads the same state traps with `overlappingAccess`, while `swiftc` reads the old value, because `Binding` writes through `get` and `set`.
- A projection's indexes are checked when the binding is read or written, as Swift's are. `ForEach(items.indices, id: \.self)` with `$items[index]` rows can make SwiftUI read a removed row's binding before `ForEach` updates, which crashes `swiftc` builds, while the engine rebuilds the whole tree at once and never reads it. Interactive programs only remove the last control, so this is not compared.
- A binding write that arrives after an earlier event in the same batch shortened its array traps with `indexOutOfRange` at the projection's line. Whether a real SwiftUI control would still call the setter in that order is not compared, because the interactive harness cannot queue two events in one batch.
- Binding ids hash the control's place in the tree and copy the projection's path on every render, outside the slices.
- Writing `@State` during `body` takes effect at once, where SwiftUI's behavior differs. Nothing rejects it yet.
- `@State` defaults run only the first time, where Swift evaluates them on every `init`, and they can run in a different order from plain field defaults. That only shows through side effects.
- A trap inside an action stops the program, and `ProgramView` keeps showing the last view. The host needs a way to show that failure.
- Turning a finished view into a `ViewNode` and drawing it still happens in one go, up to the 20,000 node limit. Only running program code is sliced.
- Slices are counted in steps, which are calls and backward jumps. A step that copies a large string or array takes longer, so 10,000 steps can still run past 16 ms. Library calls charge one step per 256 bytes of work, but one call still runs to its end, so a search or a format over a string near the memory limit can stall the main thread.
- A library call's work is charged to the step limit after it has run, and only the step limit, not the slice budget, so a slice that ends in a long library call runs past its quantum.
- `contains(_:)` with a `String` chooses Foundation's overload with `import SwiftUI` and the standard library's without, matching `swiftc` for the two import lists the engine accepts. `Text(value, format:)` is drawn as `Text` with the formatted string, which matched `swiftc` pixel for pixel in the rendered program; a locale change while a view is on screen would reformat a real `Text(_:format:)` but not the engine's string.
- The 1 ms rests cost a long action throughput. `ui-long-action.swift` rebuilds in 37 ms when run unsliced, and takes 57 ms from click to frame. Idle time counts toward the slice budget, so the first click after a pause can rest 1 ms before its rebuild.
- UI updates are still slower than in `swiftc` builds. In debug `swift test` runs on an M1 Pro, a press in `view-tree.swift` takes about 3 times as long as `swiftc`, 370 ms against 125 ms, though `body` runs for only two nodes. The time is SwiftUI layout: `swiftc` builds keep their stack layouts cached across the update, while the engine's tree, with each container's children in a `ForEach` over `AnyView` nodes, lays out again. Closing a window that shows a large tree also stalls the main thread on the next run-loop turn, by over a second for `view-tree.swift`.
- In a process that has already drawn other programs, SwiftUI drew `Text("\(x)")` as `0.000000` after `x` became `-0.0`, while a fresh process drew `-0.000000` as `swiftc` does. The engine passes `-0.0` through, so this looks like a text cache inside SwiftUI that treats equal `Double` arguments as the same. A host that runs many programs in one process could show it. SF Symbols drawn with a large font, such as `Image(systemName:).font(.largeTitle)`, also differ by one level on some edge pixels in the test process, while `dui render` in a fresh process draws them exactly as `swiftc` does, so rendered programs keep symbols at the default size. Symbols drawn with `.symbolRenderingMode(.multicolor)` or `.hierarchical` show the same one-level difference in the test process, so `image-own-methods-and-view-modifiers.swift` uses `.monochrome`; the multicolor and hierarchical forms matched `swiftc` only through a fresh `dui render`. Gradient styles drawn through `border`, `stroke`, `strokeBorder`, `background(_:in:)` and a `Toggle`'s `foregroundStyle` differ by one or two levels in the test process too, while a fresh `dui render` matches `swiftc` exactly, so `gradients-as-views-and-styles.swift` leaves them out. A colored `Text` interpolated into another, such as `Text("a \(Text("b").foregroundStyle(.orange))")`, shows the same one-level difference in the test process, so no rendered program uses one.
- In release builds on an M1 Pro, a press on `ui-dashboard.swift` stalls the main thread for about 22 ms, above the 16 ms target. Most of it is SwiftUI updating the tree and redrawing; the engine rebuilds it in under 1 ms.
- Merging a new tree with the old one allocates an argument array for every node it visits, even unchanged ones, on the main thread and outside the slices.
- The UI budgets in `UIPerformanceTests.swift` match today's speed, so they catch large slowdowns and freezes, not the gap above.
- A batch of queued presses runs against the closures of the tree before the batch, and `body` runs once at the end. Whether compiled SwiftUI evaluates `body` between two clicks that arrive during a busy main thread is unchecked.
- Small edits to `Machine.swift` can change VM speed by about 20%, and the cause is unknown.
- The ±1e9 view number limit is defined in both `EngineResolve` and `EngineVM`.
- The interpolation bridge has two `default: break` cases, for a part and for a formatted value, that the resolver makes unreachable.
- A bridged `Binding` returns the value from the node it was built from, not a live read. Real typing could show an old value between a write and the next render, and no test types into a real field.
- The `renderView` stack margin is tested only at 127 modifiers, on the test process's 8 MB main thread. A host with a smaller main thread stack is untested.
- `-1` to `-14` mark interpolation, conditional, `ForEach`, plottable, formatted text, unbounded number, color view, closed range, static value, text part, color gradient and option set nodes. `-13` and `-14` are defined in `EngineResolve` and again in `EngineSwiftUI`. `-3`, `-4`, `-8`, `-10` and `-11` are defined in `EngineBytecode` and again in the targets that use them, `-1`, `-2`, `-7` and `-9` in two targets, and `-5` and `-6` in `EngineBytecode`.
- A `UUID` row id becomes its 36-character string on every render, which allocates one string per row outside the slices.
- A `ForEach` row's action identity hashes a string id byte by byte, while its view path uses Swift string equality, so two spellings of the same id that Swift treats as equal keep their state but get a new action id.
- Action ids come from a 64-bit hash of the place in the tree. A removed place and a later new place with the same hash would share an id, so a stale closure could run the new action. The chance is about one in 2^64 per pair.
- A `Picker` whose content holds two tags that equal the selection shows the first the bridge finds, where SwiftUI's choice between two equal tags is not compared. A row whose view is an `if` inside a `ForEach` takes the row's implicit tag even when its branches hold explicit tags, where SwiftUI's precedence there is not compared.
- A menu-style `Picker` opens its menu in a popup window that the interactive harness cannot click, so choosing from a menu is not compared with `swiftc`; the menu belongs to the control and adds nothing to the host's menu bar. Segments and radio buttons are clicked by a live engine test that checks the output SwiftUI semantics give, and interactive programs compare pickers whose selection buttons change.
- `Picker` selections and tags take `Int`, `Double`, `String`, `Bool`, `UUID`, enums without payloads, and one optional of those. A `Hashable` struct or an enum with payloads as a selection is rejected, and as a tag it never matches.
- Programs that mention `Picker` or `selection:` wrap every `ForEach` row in an implicit tag node, which adds a node and a closure per row.
- `ForEach` builds every row during `body`, even inside `LazyVStack`, where SwiftUI builds only rows on screen. A trap or the node limit in a hidden row stops the engine but not `swiftc`.
- `ForEach` rows with the same id share child state and get separate action ids, where SwiftUI's behavior with duplicate ids is undefined.
- A view tree trap reports line 0, so an agent gets no location.
- The bridge gives a `ForEach` row without an id `ElementID.missing`, which the compiler never produces, so a bug there would make such rows share one SwiftUI id silently.
- `renderText` has a default case that is unreachable by construction, which a bug would turn into blank text. `SpecialChartContent` likewise draws nothing for a node that is neither `ForEach` nor conditional.
- Child view `body` runs immediately. A view that reaches itself through `contextMenu` traps at the call depth limit, though Swift would run it lazily. `NavigationLink` destinations are built only while pushed.
- The navigation node numbers -19 to -22 are defined in `EngineResolve`, `EngineBytecode` and `EngineSwiftUI`.
- A destination link's screen is built at the link's place, so if the link leaves the tree while its screen is pushed, the screen leaves the stack too. Whether SwiftUI keeps it is not compared.
- Two `navigationDestination(for:)` modifiers for one type in one stack both build a screen; the container shows the first it finds, where SwiftUI's choice is undocumented.
- A `navigationTitle` in a child view that is not inside a stack shows nothing, where a `swiftc` build on macOS sets the host window's title. Only `ContentView`'s own body is checked, so a `ContentView` used as a child inside another view's stack would be rejected.
- `dismiss()` in a view that is neither pushed nor presented does nothing, where a `swiftc` build may close the window.
- Presentations are not compared with `swiftc`: a `swiftc` build opens a real sheet or alert window that the interactive harness cannot click or close. Engine session tests check which content is built, state that starts fresh, `dismiss()` and closing, and a live test checks `onAppear`, `onDisappear`, `onDismiss`, the buttons of alerts and dialogs and the host window, against SwiftUI's documented semantics. Rendered and interactive programs compare programs whose presentations stay closed.
- The order of a sheet's `onDismiss` and its content's `onDisappear` is SwiftUI's own in the engine, both in one update, and is not compared with a `swiftc` build's real sheet.
- An action of an alert or a confirmation dialog runs before the binding is set to false, as SwiftUI documents, in one batch. Whether a `swiftc` build's `body` runs between the two is not compared.
- When two presentations are presented at once, the engine shows the first it builds at each level, and later ones are neither built nor shown. SwiftUI shows one and logs a warning, and which one is not compared.
- `.popover` is drawn as the sheet card, not beside its anchor, and a click on the dimmed layer closes it. A sheet, an alert and a dialog ignore such clicks, and no presentation closes with the Escape key. A confirmation dialog without a cancel button gets one, its `titleVisibility: .automatic` shows the title, and an alert without actions gets an OK button. These and the card's look are the engine's own, with no `swiftc` equivalent.
- A presentation whose presenter sits on a covered navigation level or an unselected tab still shows, where SwiftUI's behavior is not compared. Its card covers the whole program, so nothing below can be reached while it is open.
- An iOS host would use native presentations, which are not built.
- `presentationDetents`, `presentationDragIndicator` and the other `presentation…` modifiers are rejected, because they are not shown to work alike on macOS.
- The selection and presentation node numbers -28 to -33 are defined in `EngineResolve` and `EngineSwiftUI`, and -30 again in `EngineBytecode`.
- A `swiftc` build in a borderless test window numbers the buttons inside toolbar items without showing them, so interactive programs keep buttons out of toolbars; a live engine test clicks toolbar items and the back button instead.
- A toolbar in a child view that is not inside a stack shows nothing, where a `swiftc` build on macOS fills the host window's toolbar. `if` and `switch` in a toolbar builder are rejected.
- Tab switching is not compared with `swiftc` in an interactive program, because a `swiftc` build's tab content lagged one step behind in snapshots taken right after a switch; a live engine test checks the output a `swiftc` build printed. `TabView(selection:)` takes only `Int` and `String` values, and `tabItem` with `tag` is rejected until generic tags exist.
- Typing into the search field is not compared with `swiftc`, whose borderless test window shows no search field; a live engine test types into it and checks the filtered list. A `searchable` in a child view outside a stack shows no field.
- The navigation bar's pixels have no `swiftc` equivalent and are not compared; interactive and rendered comparisons hide it, and engine tests check its structure and controls.
- `dui check` passes programs that always trap: trees over the view limits, a `Button` inside a child of a `Button`, and a `Color`, `Font` or `Angle` value built up at run time past the view depth limit, such as `tint = tint.opacity(0.999)` 200 times in a loop, or a long chain stored in a `let` and drawn deep in the tree, which `swiftc` draws.
- A `Color`, `Font` or `Angle` value built with a number beyond ±1e9 traps when it is built, even if it is never drawn, where `swiftc` runs on. The check keeps such numbers away from SwiftUI.
- `.animation` on `Text` uses the `View` overload, where Swift uses the `Equatable` one. They differ in when they animate, so check it once programs have state.
- Computed fonts built from a text style or a size, such as `.system(.title, design: .rounded)` or `.system(size: 20)`, bypass the host's font tokens, and `.custom(_:size:)` names a host font directly.
- `DesignTokens.chartPalette` colors series only. A single-series chart uses the accent color, and symbol shapes and line styles by series have no tokens.

## Tools

- `dui bench` ignores how the run ended, and counts one line too many.
- `dui bench` opens windows for every program with `ContentView`, so it needs a window server session, and has no way to measure only the engine.

## Invalid Swift still accepted

- A `static func` of a `View` struct called from nonisolated code, which Swift rejects because the struct is main-actor isolated.
- An enum used as a member base skips the check that a `View` member or `@State` storage shadows a global.
- `guard let` and `guard case` accept a binding that redeclares a name already declared in the same scope, where Swift reports an invalid redeclaration.

## Valid Swift still refused

- An `Equatable` or `Hashable` struct that stores a SwiftUI value other than `Color`, `Font` or `Angle`, such as `Alignment` or `Edge`, because the generated table does not say which value types are `Equatable`. A string literal passed to `Array(repeating:count:)`, `Optional`, `max` or `min` inside a title, which Swift may type as a `LocalizedStringKey`.
- When two supported overloads tie, as for `Stepper("S", value: .constant(-7))`, the diagnostic blames an unsupported overload.
- A `Substring` as a view argument, such as `Text(name.prefix(4))`, which Swift passes to a `StringProtocol` parameter; wrap it in `String(...)`. `prefix`, `suffix`, `dropFirst` and `dropLast` on a range, which give a `Range` or a `Slice` in Swift.
- A `private` or `fileprivate` `==` or `!=` in a type, which Swift uses only where it is visible, and `==` declared in an enum without payloads.
- `.constant` with an integer expression that is not a bare literal, such as `Stepper("S", value: .constant(-7))`, which ties between the `Int` and `Double` entries.
- A `static let` without a type annotation that reads a later unannotated `static let`, and `static var` or closure-typed `static let` in a `View` struct, which Swift allows because the struct is main-actor isolated.
- `var body: Text` and other concrete body types, `Text` as a chart label or a `TextField` prompt, `Text + Text` (rejected with the alternative of interpolation), and `Text` methods on a value that is not written from `Text(...)` inside a SwiftUI call's arguments.
- One-sided range patterns, such as `case 90...:` and `case ..<0:`, and range patterns over strings, such as `case "0"..."9":`, which the calculator in the census uses.
- Conformances declared in an extension, such as `extension Item: Identifiable`, extensions of SwiftUI and standard library types, `static var` with `@MainActor`, and assigning to a static member.
- Strings as collections: `for character in text`, `map`, `filter` and other sequence methods on a `String`, `Array(text)`, indexes and subscripts, `switch` over a `Character`, `Character` members such as `isLetter`, `isNumber` and `asciiValue`, and `Substring` or `Character` written as a type. `split` with `maxSplits:` or `omittingEmptySubsequences:`, or with a separator that is neither a non-empty literal nor a `Character`, `padding(toLength:withPad:startingAt:)`, `trimmingCharacters(in:)` with a set other than whitespace and newlines, `prefix(while:)`, `String(cString:)`, `String(decoding:as:)` and other initializers.
- Number formatting beyond `.number`, `.percent` and `.currency(code:)` with a literal `.precision(.fractionLength(...))`: other styles such as `.notation`, `.grouping`, `.sign` and `.dateTime`, a computed precision or currency code, `formatted()` on other types, a format style in a text interpolation, as in `Text("\(value, format: .percent)")`, and `TextField(value:format:)`, which needs a generic binding.
- Math functions other than `sqrt`, `floor`, `ceil`, `sin`, `cos` and `pow`, such as `tan`, `log`, `exp` and `round`, `min` and `max` with more than two arguments, and `Int.magnitude`, which is a `UInt`.
- Ranges of types other than `Int` as values, such as `0.0..<1.0` outside `Double.random(in:)` and the view parameters that take one, printing or interpolating a range, one-sided ranges as values, `ForEach` over a stored range, and `Double.random(in:)` with a stored range.
- `stride` over `Double`, `zip`, and an `ArraySlice` or `ReversedCollection` subscripted, indexed, printed when it is reversed, stored with a written type or passed where an array is expected; wrapping it in `Array(...)` works.
- `Set`, `Dictionary`, `Date` and `Calendar`, which the census programs use for grouping, lookups, sections and countdowns.
- A string literal inside a closure called in place or an array literal, passed where a view takes a `LocalizedStringKey` or a `String`, such as `Text({ "a" }())` or `Text(["a", "b"][0])`, because Swift may infer the literal as a key.
- `CGFloat` as a type and `CGFloat(x)` as a conversion, though Swift converts between it and `Double` implicitly.
- Foundation types other than `UUID`, such as `Date` and `URL`, and `import Foundation` itself, so a `UUID` needs `import SwiftUI`.
- `UUID` ordering with `<` and `sorted()`, which recent SDKs define through `Comparable`, `UUID(uuid:)`, `hashValue`, `description` and other members besides `uuidString`, and a `UUID` in a `switch` value pattern.
- Passing an initial value for `@State` as an argument, and `@State` in a plain struct used by a view.
- Secure text entry, which needs a host capability because `SecureField` would hand a password to the program.
- Controls with a generic or other binding, such as `DatePicker` and `TextField(value:format:)`, `Slider` with `step:` and `lineLimit` with `reservesSpace:` or a range (on the safety list), `Slider` and `Stepper` with `onEditingChanged`, `Slider` over a `Float` or `CGFloat`, modifiers that take a binding other than the presentations, and bindings built with `Binding(get:set:)`, `Binding.constant` or `Binding($optional)`.
- Bindings projected through a computed property with a setter, through an optional with `?`, or through a subscript other than an array's `Int` index, such as a dictionary key; a ternary of bindings, as in `Toggle(isOn: flag ? $a : $b)`; and bindings stored in a variable, returned, interpolated or passed to a function other than through a parameter declared `Binding<T>`, and a default value for such a parameter. Swift accepts some of these.
- `ForEach` over a binding reached through a subscript whose index is computed, such as `ForEach($groups[groups.count - 1].items)`, because the row alias evaluates the data again at each use.
- `self.$name` is rejected as an unknown name, with no suggestion to write `$name`.
- `var` declarations, local functions and other statements in a view builder, `let` followed by `return` in `body` or a helper without `@ViewBuilder`, several root views in `body` or a `@ViewBuilder` helper (Swift builds a `TupleView`), an `if` or `switch` expression as a whole helper without `@ViewBuilder`, `mutating` view helpers, and view helpers used outside a view builder.
- A value pattern compared with an optional, such as `if case box?[0] = n` or `if case s?.a = e`, is reported as a `typeMismatch` though Swift accepts it by promoting the value. A value pattern on a payload-free enum, such as `case t.x.a:`, is rejected as `unsupportedType` though Swift matches it through `Equatable`.
- Optional patterns such as `if case let x? = value`, tuple patterns, `var` bindings in patterns, and type annotations in case patterns.
- An optional chain that modifies one stored field of a top-level struct while reading another, such as `s.values?[0] = s.n` at top level, is rejected with `overlappingAccess`, though `swiftc` compiles it and traps at run time when the optional is not nil. The same chain on a local that a closure or local function captures is also rejected, though `swiftc` runs it when the capture does not escape. A default value of a local function that uses any variable, or a top-level function's default that uses a local, such as `func g(_ a: Int = x)` inside a function, is rejected, though `swiftc` accepts it.
- `.infinity` outside `frame`'s `maxWidth` and `maxHeight` is reported as a generic `unsupportedMember` with no alternative, though `maxWidth: .infinity` is usually what the program meant.
- Shape views chained after `fill` or `stroke`, such as `Circle().fill(.red).stroke(.blue)`, shape-returning methods such as `trim`, `inset(by:)` and `stroke(lineWidth:)` without a style, generic shapes such as `RotatedShape`, and static shape members whose arguments the engine cannot bridge, such as `.rect(cornerSize:)`.
- A ternary of views and a parenthesized view in a view builder other than a `Color`, such as `flag ? Text("a") : Text("b")`.
- `@unknown default`, which behaves like `default` for the program's own enums.
- Charts: `Date` and other plottable types besides `Int`, `Double` and `String`, content closures with a parameter other than `Chart(data) { item in }`, interpolated `.value` labels, `chartXScale(domain:)` and other generic chart modifiers, axis content builders, `SectorMark`, and custom `ChartContent` structs.
- `nil` as a branch of a ternary, as in `flag ? "a" : nil`.
- An optional annotation on an optional binding, as in `if let y: Double? = [3].first`, where Swift promotes the value to a double optional.
- `Double` and other raw types, and protocols other than `View`, `Identifiable`, `Equatable`, `Hashable` and `CaseIterable`, such as `Codable` and `Comparable`.
- `init?(rawValue:)` on an enum that declares its own `rawValue`.
- `==` on an array whose elements are not always equal to themselves, because they hold a `Double` somewhere or use a program-written `==`, also as a field compared by a synthesized `==`. Swift's `Array ==` returns `true` for two arrays that share storage without comparing elements, and the engine does not track storage identity as Swift does.
- Operator functions other than a `static func ==` or `!=` inside the type it compares, such as a top-level `func ==` or a `static func +`, and a program-written `==` that takes another type, such as `(Point, Int)`.
- Struct values in `switch` value patterns, which Swift matches through `Equatable`.
- An `Identifiable` struct or enum with payloads identified by itself, as in `var id: Self { self }`, because rows are keyed by a number or a string.
- Reading a property of a SwiftUI value, such as `turn.degrees`, other than `color.gradient` as a style, and operators on them, such as `Angle + Angle`.
- A stored property whose type is less visible than the property, such as an internal `let items: [Item]` of a `fileprivate struct Item`, is accepted, though Swift requires the property to be no more visible than its type.
- A `public` view struct whose `body` is internal is accepted, though Swift requires `body` to be public.
- `ForEach` with `$0`, with ids other than `Int`, `String`, `UUID` or a case of an enum without payloads, over a non-literal range without `id:`, and `onDelete` or `onMove`.
- Printing, comparing or interpolating a SwiftUI value such as a `Color`, `Font` or `HorizontalAlignment`, `Color?` and other optional values as view arguments, and `ForEach` over `[Color]` by `\.self`.
- Interpolating an enum or struct value into `Text`, as in `Text("\(plan)")`, because the engine cannot describe those types yet.
- `Menu(primaryAction:)` and other actions besides `Button`, `onTapGesture`, `onLongPressGesture` and `onSubmit`, until each has an interactive program, a tap gesture whose closure takes the location, and `onLongPressGesture` with `onPressingChanged:`.
- `@State var value = seed` where the default reads a top-level variable.
- `insert(contentsOf:at:)`, `removeSubrange`, `removeAll(keepingCapacity:)` and other array mutations not listed in `EngineResolve`'s README, and `removeAll(where:)` or `sort` on a subscripted array such as `grid[0]`. `removeFirst()` on an empty array traps with Swift's index out of range message instead of its own.
- Tuples beyond `enumerated()` pairs, and printing a pair. On an `enumerated()` sequence itself, `count`, `first`, `isEmpty`, `indices`, `firstIndex` and subscripts, which Swift 6.2 adds on newer systems; wrap it in `Array(...)` first.
- A type annotation on a `for` loop's variable, as in `for value: Double in [1, 2]`.
- Overloads that differ only by result type, for static functions as for methods, and a static method used as a value.
- A static or stored property without a type annotation that something resolved earlier reads as another type, such as `static let a: Int? = b` above `static let b = 2`; annotating it fixes it.
- A diagnostic code of its own for modifiers the engine leaves out on purpose, such as `keyboardShortcut`, so an agent can tell them from ones not supported yet without reading the message.
- `reduce(into:)`, `prefix(while:)`, `drop(while:)`, `split` on arrays, `partition`, `elementsEqual` and other collection methods not listed in `EngineResolve`'s README, operators passed as functions other than `+`, `-`, `*` and `/` to `reduce` and `<`, `>`, `<=` and `>=` to `sorted(by:)`, `max(by:)` and `min(by:)`, and a `map` result typed from its context, as in `let r: [Int?] = numbers.map { $0 }`.
- A method used as a value on anything but an immutable `self`, such as `item.describe` or a method of a `var`, and an overloaded method used as a value, even where Swift picks one overload from context, as in `Button("Reset", action: reset)` beside a `reset(to:)`.
- Computed values of types other than `Font`, `Color`, `Angle`, `UnitPoint`, `Gradient`, `Animation`, `AnyTransition` and `ContentTransition`, `nil` other than for `.animation(nil, value:)` and `withAnimation(nil)`, option sets built other than from an array literal, such as `Edge.Set(arrayLiteral:)` or `.union`, `if` and `switch` expressions of values, and backticked names.
- A computed style that starts from a non-color style, such as `.secondary.opacity(0.5)`, is rejected, because Swift reads it as the style's own `opacity`, which the engine does not bridge.
- Shape styles written with their own type, such as `HierarchicalShapeStyle.secondary` or `Material.thin`, and styles built by a function other than the gradient ones, such as `.shadow(.drop(radius: 2))` or `.blendMode(.multiply)`.
- Gradients with `Gradient.Stop` values, gradients built from an `AnyGradient`, such as `.linearGradient(Color.red.gradient, startPoint:endPoint:)`, `MeshGradient`, a gradient or `Gradient` stored in a variable, a gradient in a ternary, and a gradient passed to `tint`, whose optional generic the engine limits to colors.
- `.formStyle(.grouped)` is on the safety list because nested grouped forms hang the main thread. A limit on how deeply forms nest at run time would let it back.
- Styles written as instances or built by a function, such as `.buttonStyle(BorderedButtonStyle())` or `.listStyle(.inset(alternatesRowBackgrounds: true))`, and custom style structs.
- `GridItem.Size.adaptive`, which the generator leaves out because it makes one column per minimum width: a grid in a frame 1e9 wide hung the main thread for over a minute, and a minimum that cancels the spacing crashed SwiftUI. `GridItem.Size.flexible` takes only literal bounds with `minimum` at most `maximum`, because SwiftUI traps on `minimum` above a positive `maximum` and its rule for other values is unknown, and `maximum: .infinity` is rejected.
- `List` and `ForEach` over data, `List(selection:)`, `Section(isExpanded:)` and other container initializers with a binding or a data collection, and initializers that take a view as an argument instead of a closure, such as `Section(header: Text("H"))`, which is reported with the closure spelling as the alternative.
- `private(set)`, `var` globals read from `body`, and private members in parameter defaults.
- `NavigationStack(path:)` and `NavigationPath`, `navigationDestination(isPresented:)` and `(item:)`, `NavigationSplitView`, `if` and `switch` in a toolbar builder, `ToolbarItem(id:)`, `TabView(selection:)` over values other than `Int` and `String`, `tabItem` with `tag`, `Tab` modifiers other than `badge`, and `@Environment` keys other than `\.dismiss`.
- Key paths stored in a variable or passed where a function of two parameters is expected, key paths with optional chaining, subscripts or methods, and key paths whose property type differs from the expected result only by optional promotion.
- A type declared inside a function, closure or extension, a nested view written with its outer type in a view builder, such as `Screens.Home()`, `typealias` and other declarations inside a type, and the bare name `ID` inside an `Identifiable` type, which Swift reads as its associated type.
