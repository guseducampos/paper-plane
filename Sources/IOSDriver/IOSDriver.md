# IOSDriver

Drives a SwiftUI app in the iOS simulator the same way for an interpreted program in `PaperPlaneHost` and for a `swiftc` build of the same program, so `Scripts/test-ios.sh compare` can compare them. It uses UIKit, so engine targets must not depend on it. See the [architecture overview](../../Docs/Architecture.md).

## What it builds

- `IOSStep`: a step from the JSON form in `Scripts/ios-programs/compared.json`. A number presses that control, `{"type": n, "text": "abc"}` replaces the text of the nth text field, `{"submit": n}` presses Return in it, `{"element": "Label"}` activates the first element in layout order with that accessibility label, of any trait, and `{"wait": seconds}` only settles.
- `IOSControls`: finds controls through the app's own accessibility tree. Actions are the elements with the button trait that are enabled, which includes buttons, links, toggles, tab bar items, toolbar items and the back button, numbered in layout order: top to bottom, then left to right, by their frames on screen. When a view in a window is accessibility-modal, as a sheet's container is, only that view's subtree counts, as for VoiceOver. Text fields are the `UITextField` and editable `UITextView` views, numbered the same way.
- `IOSDriver`: waits for the app to settle, writes `frame 0` to `driver.txt` in the results folder and waits until the script has taken its screenshot and created `shot-0`, then runs each step, settles and repeats, and ends with `steps done`. A press calls `accessibilityActivate()` on the element, which runs the control's own action as VoiceOver does; when the element refuses, it sends the primary action of the `UIControl` under the element's activation point, if there is one. Typing focuses the field, selects its text, inserts each character through `UIKeyInput` and ends editing, so no keyboard or caret is drawn. Settling waits 900 ms, so pushes, sheets and other animations finish, and then until the host says it is idle, which only `PaperPlaneHost` does.

## How it works

```mermaid
flowchart LR
    script["Scripts/ios-compare.sh"] -->|"simctl launch with PAPER_PLANE_STEPS"| app["PaperPlaneHost or a swiftc build"]
    app --> driver["IOSDriver"]
    driver -->|"frame n"| script
    script -->|"simctl io screenshot, then shot-n"| driver
    driver -->|"accessibilityActivate, insertText"| swiftui["SwiftUI controls"]
```

What it cannot drive: the actions of a confirmation dialog drawn as a popover and the rows of a `List(selection:)`, which refuse activation in both apps; swipes, so swipe-to-dismiss, swipe back, swipe actions and pull to refresh; long presses, drags and double taps; a control without the button trait, such as a slider or a stepper's halves; and the keyboard itself. The script compiles this same file into every `swiftc` build, so both sides find and press controls with identical code.

## Files

- `IOSDriver.swift`: all of the above.
