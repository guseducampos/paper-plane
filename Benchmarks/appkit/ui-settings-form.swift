import AppKit

private enum Plan {
    case free
    case pro
    case team
}

@MainActor
private func settingRow(title: String, detail: String) -> NSStackView {
    let saved = perfLabel("", color: .systemGreen)
    saved.isHidden = true
    let note = PerfTextField(placeholder: "Note for \(title)") { text in
        saved.stringValue = "Saved: \(text)"
        saved.isHidden = text.isEmpty
    }
    note.isHidden = true
    let toggle = PerfCheckbox(title) { isOn in
        note.isHidden = !isOn
        saved.isHidden = !isOn || note.stringValue.isEmpty
    }
    toggle.font = .boldSystemFont(ofSize: 13)
    let row = perfStack(.vertical, spacing: 4, alignment: .leading, [toggle, perfLabel(detail, font: .systemFont(ofSize: 10), color: .gray), note, saved])
    row.edgeInsets = NSEdgeInsets(top: 4, left: 0, bottom: 4, right: 0)
    perfFillWidth(note, of: row)
    return row
}

@MainActor
private func settingsSection(name: String, first: Int, count: Int) -> NSView {
    let column = perfStack(.vertical, alignment: .leading, [perfLabel(name, font: .systemFont(ofSize: 17, weight: .bold))])
    for number in first..<(first + count) {
        let row = settingRow(title: "Option \(number)", detail: "Controls feature number \(number) of \(name)")
        let divider = NSBox()
        divider.boxType = .separator
        column.addArrangedSubview(row)
        column.addArrangedSubview(divider)
        perfFillWidth(row, of: column)
        perfFillWidth(divider, of: column)
    }
    let bordered = NSView()
    bordered.wantsLayer = true
    bordered.layer?.borderWidth = 1
    bordered.layer?.borderColor = NSColor.gray.cgColor
    perfFill(bordered, with: column, inset: 8)
    return bordered
}

@MainActor
private final class Settings {
    var plan = Plan.free
    let planHolder = perfStack(.vertical, alignment: .leading, [])
    let emailHolder = perfStack(.vertical, alignment: .leading, [])

    func show(_ view: NSView, in holder: NSStackView) {
        for shown in holder.arrangedSubviews {
            holder.removeArrangedSubview(shown)
            shown.removeFromSuperview()
        }
        holder.addArrangedSubview(view)
    }

    func planView() -> NSView {
        switch plan {
        case .free:
            return perfLabel("Free plan: 3 projects")
        case .pro:
            let star = NSImageView(image: NSImage(systemSymbolName: "star.fill", accessibilityDescription: nil) ?? NSImage())
            star.contentTintColor = .systemYellow
            return perfStack(.horizontal, alignment: .centerY, [star, perfLabel("Pro plan: unlimited projects")])
        case .team:
            return perfStack(.vertical, alignment: .leading, [perfLabel("Team plan", font: .boldSystemFont(ofSize: 13)), perfLabel("Shared projects and roles")])
        }
    }

    func nextPlan() {
        switch plan {
        case .free: plan = .pro
        case .pro: plan = .team
        case .team: plan = .free
        }
        show(planView(), in: planHolder)
    }
}

@MainActor
func makeContentView() -> NSView {
    let settings = Settings()
    let greeting = perfLabel("Add a name so people recognize you", color: .systemOrange)
    let name = PerfTextField(placeholder: "Display name") { text in
        greeting.stringValue = text.isEmpty ? "Add a name so people recognize you" : "Hello, \(text)"
        greeting.textColor = text.isEmpty ? .systemOrange : .labelColor
    }
    settings.show(settings.planView(), in: settings.planHolder)
    settings.show(PerfButton("Add email") { settings.show(perfLabel("Email: ada@example.com"), in: settings.emailHolder) }, in: settings.emailHolder)
    let sections = [
        settingsSection(name: "General", first: 0, count: 12),
        settingsSection(name: "Privacy", first: 12, count: 12),
        settingsSection(name: "Advanced", first: 24, count: 16),
    ]
    let column = perfStack(.vertical, spacing: 16, alignment: .leading, [
        perfLabel("Settings", font: .systemFont(ofSize: 26, weight: .bold)),
        name,
        greeting,
        PerfButton("Next plan") { settings.nextPlan() },
        settings.planHolder,
        PerfCheckbox("Notifications", isOn: true),
        settings.emailHolder,
    ] + sections)
    column.edgeInsets = NSEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
    perfFillWidth(name, of: column, inset: 16)
    for section in sections {
        perfFillWidth(section, of: column, inset: 16)
    }
    let document = PerfFlippedView()
    perfFill(document, with: column)
    let scroll = NSScrollView()
    scroll.hasVerticalScroller = true
    scroll.drawsBackground = false
    document.translatesAutoresizingMaskIntoConstraints = false
    scroll.documentView = document
    NSLayoutConstraint.activate([
        document.topAnchor.constraint(equalTo: scroll.contentView.topAnchor),
        document.leadingAnchor.constraint(equalTo: scroll.contentView.leadingAnchor),
        document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
    ])
    let root = PerfContainer()
    perfFill(root, with: scroll)
    perfFixSize(root, width: 480, height: 900)
    return root
}
