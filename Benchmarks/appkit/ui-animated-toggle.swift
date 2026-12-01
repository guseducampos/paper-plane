import AppKit

@MainActor
private final class Expansion {
    var expanded = false
    var presses = 0
    var details: [NSTextField] = []
    var chevrons: [NSImageView] = []
    let pressed = perfLabel("Pressed 0 times", font: .boldSystemFont(ofSize: 13))

    func chevron() -> NSImage {
        NSImage(systemSymbolName: expanded ? "chevron.up" : "chevron.down", accessibilityDescription: nil) ?? NSImage()
    }

    func toggle(_ button: NSButton) {
        expanded.toggle()
        presses += 1
        button.title = expanded ? "Collapse" : "Expand"
        pressed.stringValue = "Pressed \(presses) times"
        let image = chevron()
        for detail in details {
            detail.isHidden = !expanded
        }
        for chevron in chevrons {
            chevron.image = image
        }
    }
}

@MainActor
func makeContentView() -> NSView {
    let expansion = Expansion()
    let button = PerfButton("Expand")
    button.onPress = { [unowned button] in expansion.toggle(button) }
    let column = perfStack(.vertical, alignment: .leading, [button, expansion.pressed])
    column.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
    perfFixSize(column, width: 360)
    for number in 0..<60 {
        let chevron = NSImageView(image: expansion.chevron())
        let detail = perfLabel("Details for item \(number)", font: .systemFont(ofSize: 10), color: .secondaryLabelColor)
        detail.isHidden = true
        expansion.chevrons.append(chevron)
        expansion.details.append(detail)
        let heading = perfStack(.horizontal, alignment: .centerY, [perfLabel("Item \(number)"), perfSpacer(), chevron])
        let item = perfStack(.vertical, spacing: 2, alignment: .leading, [heading, detail])
        item.edgeInsets = NSEdgeInsets(top: 2, left: 0, bottom: 2, right: 0)
        perfFillWidth(heading, of: item)
        column.addArrangedSubview(item)
        perfFillWidth(item, of: column, inset: 16)
    }
    return column
}
