import AppKit

@MainActor
private func makeRow(_ number: Int) -> NSView {
    let status = perfLabel("Open", color: .systemBlue)
    let toggle = PerfCheckbox("Done") { isOn in
        status.stringValue = isOn ? "Done" : "Open"
        status.textColor = isOn ? .systemGreen : .systemBlue
    }
    let row = perfStack(.horizontal, alignment: .centerY, [perfLabel("Row \(number)", font: .boldSystemFont(ofSize: 13)), perfSpacer(), toggle, status])
    row.edgeInsets = NSEdgeInsets(top: 4, left: 4, bottom: 4, right: 4)
    return row
}

@MainActor
private final class Rows {
    let stack = perfStack(.vertical, alignment: .leading, [])
    var count = 0

    func addRow() {
        let row = makeRow(count)
        stack.addArrangedSubview(row)
        perfFillWidth(row, of: stack, inset: 16)
        count += 1
    }
}

@MainActor
func makeContentView() -> NSView {
    let rows = Rows()
    let echo = perfLabel("Note: ")
    let note = PerfTextField(placeholder: "Note") { echo.stringValue = "Note: \($0)" }
    rows.stack.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
    rows.stack.addArrangedSubview(PerfButton("Add row") { rows.addRow() })
    rows.stack.addArrangedSubview(note)
    rows.stack.addArrangedSubview(echo)
    perfFillWidth(note, of: rows.stack, inset: 16)
    perfFixSize(rows.stack, width: 360)
    for _ in 0..<200 {
        rows.addRow()
    }
    return rows.stack
}
