import AppKit

@MainActor
private func branch(_ depth: Int) -> NSView {
    guard depth > 0 else { return NSButton(title: "Leaf", target: nil, action: nil) }
    return perfStack(.vertical, alignment: .centerX, [branch(depth - 1), branch(depth - 1), NSButton(title: "Branch", target: nil, action: nil)])
}

@MainActor
private func chain(_ depth: Int) -> NSView {
    guard depth > 0 else { return branch(10) }
    let padded = NSView()
    perfFill(padded, with: chain(depth - 1), inset: 1)
    return padded
}

@MainActor
private final class Presses {
    var count = 0
}

@MainActor
func makeContentView() -> NSView {
    let presses = Presses()
    let pressed = PerfButton("Pressed 0")
    pressed.onPress = { [unowned pressed] in
        presses.count += 1
        pressed.title = "Pressed \(presses.count)"
    }
    return perfStack(.vertical, alignment: .centerX, [pressed, chain(40)])
}
