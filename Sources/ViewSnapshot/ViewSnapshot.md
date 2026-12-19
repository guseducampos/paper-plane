# ViewSnapshot

Renders any SwiftUI view to a PNG, for tests and `paperplane render`. It uses AppKit, so it stays out of the engine targets. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `snapshotPNG(of:)`: returns PNG data.
- `writeSnapshot(of:toPath:)`: writes that PNG to a file.
- `LiveSnapshot`: keeps a view alive across interaction steps and takes an image after each one. A step is an `InteractionStep`: a press, a double click, a held press, a toggle, text typed into a field, or Return pressed in a field. Each `LiveSnapshot` has its own window, ordered front at a position off every screen, because SwiftUI only runs a control's own event handling in a window that is on screen. A press is a mouse click at the control's center, a double click two clicks there with click counts 1 and 2, a held press a mouse-down, a wait of the step's seconds and a mouse-up, a toggle a click on its checkbox, typing a click into the field, select all, real key events, and a submit a click into the field and the Return key. Every step then ends editing so no caret is drawn. `finish()` closes the window. Its `animationBehavior` is `.none`: with the default, ordering each off-screen window front or out started an `NSAnimation` in its threaded mode whose dispatch worker thread blocked forever, one per window, so after about 64 live windows in one process the global dispatch queue ran nothing more, and a transport that answers on it, as the `AsyncImage` live test's does, never answered. `Tests/EngineTests/LiveWindowThreadTests.swift`, inside `OneAtATimeOnTheMainActor`, opens a warm-up window and then 80 more, in about 3 seconds, and checks that the global queue still runs and that fewer than 20 threads are left; without the fix both checks fail. A live window showing a `Menu`, a menu-style `Picker` and a `help` tooltip, opened and closed 100 times, left no threads behind; opening the menus themselves was not driven, because a real click starts AppKit's modal menu tracking, which the driver cannot end.
- Animations: a `LiveSnapshot` disables every animation in its view, explicit and implicit, with a `transaction` outside everything else it adds, the white background included, that clears the animation and sets `disablesAnimations`, unless it is made with `animates: true`. Inside the transaction, the background's size change after a `withAnimation` was still animated and the image caught it midway. Both sides of an interactive comparison use the same rule, so each image is the settled frame, without waiting for an animation to finish. A `repeatForever` animation would be compared as its target state, but interactive programs leave it out, because a program that never settles belongs in a live test. With `animates: true`, `writeInteractiveSnapshots` takes `performTimed` steps and saves, besides each settled image taken `animationSettleSeconds`, 2.6 seconds, after the click, an image with `imageNow()` at each of `animationSampleSeconds`, 0.2 and 0.9 seconds after it, so an interactive comparison can tell which views were still moving at those times.
- `LiveSnapshot.click(at:)`: one real click at a point, for parts of a control a step cannot name.
- `LiveSnapshot.contextMenuTitles(at:)`: the class of the view under a point and the titles of the menu it gives a right click, without showing it, so a test can check that no item opens a link.
- `LiveSnapshot.frame(of:)`, `contentBounds`, `largestScrolledContentHeight`, `windowTitle`, `windowHasToolbar` and `windowHasSheetOrChild`: where a control is, the document height of the tallest scroll view in the window (a `List`'s table), and whether anything changed the window's title or toolbar.
- `LiveSnapshot.begin(_:)`: sends a step's events and returns the instant just before the one that triggers the program, the mouse-up of a click or the first key, without waiting afterwards.
- `LiveSnapshot.measure(_:limit:isBusy:)`: times one step from its triggering event until the new frame is drawn, and records the longest main-thread stall. It waits in 1 ms sleeps until `isBusy` is false for two wake-ups in a row, then forces a layout and a draw. `firstDraw` is the time of the first layout and draw. `writeInteractionTimings(of:steps:)` prints these timings, so a `swiftc` build reports the same numbers as the engine.
- `FrameReporter` and `ControlFrames`: an invisible background that records a control's frame, so a step knows where to click. Accessibility gives no elements in a test process, so it cannot locate controls.
- `RecordingNavigationLink`: a real `NavigationLink`, with its destination or value initializers, recorded with the buttons, for programs that use links.
- `RecordingButton` and `RecordingToggle`, with their `systemImage:` and `role:` forms, and `RecordingTextField`, which also takes `value:format:`: stand in for the controls in `swiftc` test builds. Each renders the real control through the same initializer the program used, with a `FrameReporter` numbered in the order controls appear, buttons apart from bindings.
- `recordingOnTapGesture`, `recordingOnLongPressGesture` and `recordingOnSubmit`: the same for those modifiers, numbered with the buttons. `withRecordingGestures(_:)` renames the program's `.onTapGesture`, `.onLongPressGesture` and `.onSubmit` to them, because a type alias cannot stand in for a method. The engine's bridge numbers these modifiers as actions too, so the two sides count the same controls.

## How it works

```mermaid
flowchart LR
    view["SwiftUI view"] --> light["Light appearance, white background"]
    light --> host["NSHostingView in one shared offscreen window, or its own window for LiveSnapshot"]
    host --> bitmap["Bitmap"]
    bitmap --> png["PNG"]
```

A view wider or taller than 8192 points, or over 16 million square points, returns no image, so a program cannot force a huge allocation. `snapshotPNG(of:inFixedSize:)` draws at a fixed size instead, which is how a real window behaves, and the sweep test uses it.

It uses `NSHostingView` instead of `ImageRenderer`, because `ImageRenderer` cannot draw AppKit-backed controls such as buttons on macOS. `cacheDisplay` does not draw what the window server composites, so the title of a `TabView`'s selected segment, which macOS 26 draws through a Liquid Glass portal layer, is missing from every snapshot, in `swiftc` builds and the engine alike.

The conformance harness compiles this same file into each `swiftc` program, so both sides of a pixel comparison use identical rendering code.

## Files

- `ViewSnapshot.swift`: all of the above. `InteractionStep.scroll(to:)` sets the vertical offset of the largest scroll view in the window, by moving its clip view and reflecting it, the same in a `swiftc` build and the engine; it locates no control. `InteractionStep.rowAction(_:)` runs the first trailing row action of a row of the window's first `NSTableView`, which is how a macOS `List` carries `swipeActions`: it asks the table's delegate for the row's actions and calls the action's handler, read by key value coding, after checking that the action's class declares a `handler` property, because `NSTableViewRowAction` does not publish it, so a renamed key fails the step instead of raising (accessibility exposes no custom action for these rows in an offscreen window), the same in a `swiftc` build and the engine; it locates no control, and fails when the row has no action.

`LiveSnapshot.textFieldFrames()` and `focusRingFrames()` find controls a host drew without a decorator, by their `NSTextField` and SwiftUI's focus ring subviews, because SwiftUI builds no accessibility children in a process no assistive client has asked; `isEditingText` says whether a text field holds focus.
