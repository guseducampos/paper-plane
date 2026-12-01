import AppKit
import Foundation

private let appKitSettledTicks = 2
private let appKitTeardownPause = Duration.milliseconds(500)
private let appKitDeleteKeyCode: UInt16 = 51

@MainActor
final class PerfButton: NSButton {
    var onPress: () -> Void = {}

    convenience init(_ title: String, onPress: @escaping () -> Void = {}) {
        self.init(title: title, target: nil, action: nil)
        self.onPress = onPress
        target = self
        action = #selector(pressed)
    }

    @objc private func pressed() {
        onPress()
    }
}

@MainActor
final class PerfCheckbox: NSButton {
    var onChange: (Bool) -> Void = { _ in }

    convenience init(_ title: String, isOn: Bool = false, onChange: @escaping (Bool) -> Void = { _ in }) {
        self.init(checkboxWithTitle: title, target: nil, action: nil)
        self.onChange = onChange
        state = isOn ? .on : .off
        target = self
        action = #selector(changed)
    }

    @objc private func changed() {
        onChange(state == .on)
    }
}

@MainActor
final class PerfTextField: NSTextField, NSTextFieldDelegate {
    var onChange: (String) -> Void = { _ in }

    convenience init(placeholder: String, onChange: @escaping (String) -> Void = { _ in }) {
        self.init(string: "")
        self.onChange = onChange
        placeholderString = placeholder
        delegate = self
    }

    func controlTextDidChange(_ notification: Notification) {
        onChange(stringValue)
    }
}

@MainActor
final class PerfContainer: NSView {
    var retained: [AnyObject] = []
}

@MainActor
final class PerfFlippedView: NSView {
    override var isFlipped: Bool { true }
}

@MainActor
func perfLabel(_ text: String, font: NSFont = .systemFont(ofSize: NSFont.systemFontSize), color: NSColor = .labelColor) -> NSTextField {
    let label = NSTextField(labelWithString: text)
    label.font = font
    label.textColor = color
    return label
}

@MainActor
func perfStack(_ orientation: NSUserInterfaceLayoutOrientation, spacing: CGFloat = 8, alignment: NSLayoutConstraint.Attribute, _ views: [NSView]) -> NSStackView {
    let stack = NSStackView(views: views)
    stack.orientation = orientation
    stack.spacing = spacing
    stack.alignment = alignment
    stack.distribution = .fill
    return stack
}

@MainActor
func perfSpacer() -> NSView {
    let spacer = NSView()
    spacer.setContentHuggingPriority(NSLayoutConstraint.Priority(1), for: .horizontal)
    spacer.setContentCompressionResistancePriority(NSLayoutConstraint.Priority(1), for: .horizontal)
    return spacer
}

@MainActor
func perfFill(_ container: NSView, with child: NSView, inset: CGFloat = 0) {
    child.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(child)
    NSLayoutConstraint.activate([
        child.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: inset),
        child.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -inset),
        child.topAnchor.constraint(equalTo: container.topAnchor, constant: inset),
        child.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -inset),
    ])
}

@MainActor
func perfFillWidth(_ view: NSView, of stack: NSView, inset: CGFloat = 0) {
    view.widthAnchor.constraint(equalTo: stack.widthAnchor, constant: -2 * inset).isActive = true
}

@MainActor
func perfFixSize(_ view: NSView, width: CGFloat, height: CGFloat? = nil) {
    view.widthAnchor.constraint(equalToConstant: width).isActive = true
    if let height {
        view.heightAnchor.constraint(equalToConstant: height).isActive = true
    }
}

@MainActor
func perfScrollingTable(_ table: NSTableView, rowHeight: CGFloat) -> NSScrollView {
    let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("column"))
    column.resizingMask = .autoresizingMask
    table.addTableColumn(column)
    table.headerView = nil
    table.rowHeight = rowHeight
    table.columnAutoresizingStyle = .lastColumnOnlyAutoresizingStyle
    let scroll = NSScrollView()
    scroll.documentView = table
    scroll.hasVerticalScroller = true
    scroll.drawsBackground = false
    return scroll
}

private enum AppKitStep {
    case press(Int)
    case toggle(Int)
    case type(Int, String)
}

private func appKitSteps(fromJSON text: String) -> [AppKitStep]? {
    guard let items = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [Any] else { return nil }
    var steps: [AppKitStep] = []
    for item in items {
        if let index = item as? Int {
            steps.append(.press(index))
        } else if let object = item as? [String: Any], let index = object["toggle"] as? Int, object["to"] is Bool {
            steps.append(.toggle(index))
        } else if let object = item as? [String: Any], let index = object["type"] as? Int, let text = object["text"] as? String {
            steps.append(.type(index, text))
        } else {
            return nil
        }
    }
    return steps
}

private struct AppKitTiming {
    let total: Duration
    let longestStall: Duration
}

@MainActor
private final class AppKitLive {
    private let window: NSWindow
    private let content: NSView
    private let holder = PerfFlippedView()
    private(set) var firstDraw: Duration = .zero

    init(_ content: NSView) {
        self.content = content
        content.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(content)
        let smallestWidth = content.widthAnchor.constraint(equalToConstant: 0)
        let smallestHeight = content.heightAnchor.constraint(equalToConstant: 0)
        smallestWidth.priority = NSLayoutConstraint.Priority(1)
        smallestHeight.priority = NSLayoutConstraint.Priority(1)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: holder.topAnchor),
            content.leadingAnchor.constraint(equalTo: holder.leadingAnchor),
            smallestWidth,
            smallestHeight,
        ])
        holder.appearance = NSAppearance(named: .aqua)
        window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: 1, height: 1), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.animationBehavior = .none
        window.backgroundColor = .white
        window.appearance = NSAppearance(named: .aqua)
        window.contentView = holder
        window.orderFrontRegardless()
        let drawStart = ContinuousClock.now
        fitAndDraw()
        firstDraw = drawStart.duration(to: .now)
        settle()
    }

    var contentBounds: CGRect {
        content.bounds
    }

    func measure(_ step: AppKitStep, limit: Duration = .seconds(30)) -> AppKitTiming? {
        guard let start = begin(step) else { return nil }
        let deadline = start + limit
        var last = ContinuousClock.now
        var longest = start.duration(to: last)
        var quietTicks = 0
        while quietTicks < appKitSettledTicks, last < deadline {
            runTheRunLoop(for: .milliseconds(1))
            let now = ContinuousClock.now
            longest = max(longest, last.duration(to: now))
            last = now
            quietTicks += 1
        }
        fitAndDraw()
        let end = ContinuousClock.now
        longest = max(longest, last.duration(to: end))
        endEditing()
        return AppKitTiming(total: start.duration(to: end), longestStall: longest)
    }

    func writeImage(to path: String) {
        guard let bitmap = holder.bitmapImageRepForCachingDisplay(in: holder.bounds) else { return }
        holder.cacheDisplay(in: holder.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }

    func finish() {
        window.orderOut(nil)
        window.contentView = nil
        window.close()
    }

    private func begin(_ step: AppKitStep) -> ContinuousClock.Instant? {
        settle()
        switch step {
        case .press(let index):
            let buttons = controls(PerfButton.self)
            guard index < buttons.count else { return nil }
            return click(buttons[index])
        case .toggle(let index):
            let boxes = controls(PerfCheckbox.self)
            guard index < boxes.count else { return nil }
            return click(boxes[index])
        case .type(let index, let text):
            let fields = controls(PerfTextField.self)
            guard index < fields.count, window.makeFirstResponder(fields[index]) else { return nil }
            settle()
            guard let editor = window.firstResponder as? NSTextView else { return nil }
            editor.isAutomaticSpellingCorrectionEnabled = false
            editor.isAutomaticTextReplacementEnabled = false
            editor.isAutomaticQuoteSubstitutionEnabled = false
            editor.isAutomaticDashSubstitutionEnabled = false
            editor.isAutomaticTextCompletionEnabled = false
            editor.inlinePredictionType = .no
            editor.selectAll(nil)
            let start = ContinuousClock.now
            if text.isEmpty {
                press(key: "\u{7F}", code: appKitDeleteKeyCode)
            }
            for character in text {
                press(key: String(character), code: 0)
            }
            return start
        }
    }

    private func controls<Control: NSView>(_ kind: Control.Type) -> [Control] {
        descendants(of: content)
            .compactMap { $0 as? Control }
            .filter { !$0.isHiddenOrHasHiddenAncestor && $0.window != nil }
            .map { (control: $0, frame: $0.convert($0.bounds, to: nil)) }
            .sorted { first, second in
                let firstRow = (-first.frame.midY).rounded()
                let secondRow = (-second.frame.midY).rounded()
                return firstRow == secondRow ? first.frame.minX < second.frame.minX : firstRow < secondRow
            }
            .map(\.control)
    }

    private func descendants(of view: NSView) -> [NSView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }

    private func click(_ control: NSView) -> ContinuousClock.Instant {
        let center = control.convert(NSPoint(x: control.bounds.midX, y: control.bounds.midY), to: nil)
        let start = ContinuousClock.now
        if let release = mouseEvent(.leftMouseUp, at: center) {
            NSApplication.shared.postEvent(release, atStart: false)
        }
        if let press = mouseEvent(.leftMouseDown, at: center) {
            window.sendEvent(press)
        }
        while let leftover = NSApplication.shared.nextEvent(matching: .leftMouseUp, until: nil, inMode: .default, dequeue: true) {
            window.sendEvent(leftover)
        }
        return start
    }

    private func mouseEvent(_ type: NSEvent.EventType, at location: NSPoint) -> NSEvent? {
        NSEvent.mouseEvent(
            with: type,
            location: location,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber,
            context: nil,
            eventNumber: 0,
            clickCount: 1,
            pressure: 1
        )
    }

    private func press(key: String, code: UInt16) {
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let event = NSEvent.keyEvent(
                with: type,
                location: .zero,
                modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber,
                context: nil,
                characters: key,
                charactersIgnoringModifiers: key,
                isARepeat: false,
                keyCode: code
            ) else { continue }
            window.sendEvent(event)
        }
    }

    private func endEditing() {
        guard window.firstResponder is NSTextView else { return }
        window.makeFirstResponder(nil)
        settle()
    }

    private func settle() {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        fit()
    }

    private func fit() {
        holder.layoutSubtreeIfNeeded()
        let size = CGSize(width: max(content.frame.width.rounded(.up), 1), height: max(content.frame.height.rounded(.up), 1))
        guard size != holder.frame.size else { return }
        window.setContentSize(size)
        holder.frame = NSRect(origin: .zero, size: size)
        holder.layoutSubtreeIfNeeded()
    }

    private func fitAndDraw() {
        fit()
        holder.display()
    }
}

@MainActor
private func runTheRunLoop(for duration: Duration) {
    let end = ContinuousClock.now + duration
    while true {
        let remaining = ContinuousClock.now.duration(to: end)
        guard remaining > .zero else { return }
        CFRunLoopRunInMode(.defaultMode, perfMilliseconds(remaining) / 1000, false)
    }
}

@MainActor
private func appKitShow(_ view: NSView, prefix: String) -> AppKitLive {
    let live = AppKitLive(view)
    perfLine("\(prefix)draw", perfMilliseconds(live.firstDraw))
    perfLine("\(prefix)first", perfMilliseconds(live.firstDraw))
    return live
}

@MainActor
func runAppKitPerf(_ makeView: () -> NSView) -> Int32 {
    perfLine("start_to_main", perfMillisecondsSinceProcessStart())
    let arguments = CommandLine.arguments
    guard arguments.count >= 2, let steps = appKitSteps(fromJSON: arguments[1]) else {
        FileHandle.standardError.write(Data("usage: program <steps.json>\n".utf8))
        return 2
    }
    let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "timing")
    defer { ProcessInfo.processInfo.endActivity(activity) }
    perfStartApplication()
    perfLine("before_show", perfMillisecondsSinceProcessStart())
    let entry = perfStampNextRunLoopEntry()
    let live = appKitShow(makeView(), prefix: "")
    perfLine("cold", perfTakeRunLoopEntryStamp(entry))
    perfLine("cold_settled", perfMillisecondsSinceProcessStart())
    perfLine("window", Double(live.contentBounds.width), Double(live.contentBounds.height))
    perfUsageLines("first", perfOwnUsage())
    for (index, step) in steps.enumerated() {
        guard let timing = live.measure(step) else {
            FileHandle.standardError.write(Data("step \(index) found no control or did not finish\n".utf8))
            return 1
        }
        perfLine("step", Double(index), perfMilliseconds(timing.total), perfMilliseconds(timing.longestStall))
    }
    perfUsageLines("steps", perfOwnUsage())
    if let path = ProcessInfo.processInfo.environment["PERF_APPKIT_SNAPSHOT"] {
        live.writeImage(to: path)
    }
    live.finish()
    runTheRunLoop(for: appKitTeardownPause)
    let warmStart = perfMillisecondsSinceProcessStart()
    let warmEntry = perfStampNextRunLoopEntry()
    let warm = appKitShow(makeView(), prefix: "warm_")
    perfLine("warm_total", perfTakeRunLoopEntryStamp(warmEntry) - warmStart)
    perfUsageLines("warm", perfOwnUsage())
    warm.finish()
    return 0
}
