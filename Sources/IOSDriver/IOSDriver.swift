#if canImport(UIKit)
import Foundation
import UIKit

public enum IOSStep: Equatable, Sendable {
    case press(Int)
    case type(Int, text: String)
    case submit(Int)
    case wait(Double)
    case element(String)

    public static func decodeList(_ json: String) -> [IOSStep]? {
        guard let items = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [Any] else { return nil }
        var steps: [IOSStep] = []
        for item in items {
            guard let step = step(from: item) else { return nil }
            steps.append(step)
        }
        return steps
    }

    private static func step(from item: Any) -> IOSStep? {
        if let number = item as? Int { return .press(number) }
        guard let object = item as? [String: Any] else { return nil }
        if let number = object["type"] as? Int, let text = object["text"] as? String { return .type(number, text: text) }
        if let number = object["submit"] as? Int { return .submit(number) }
        if let number = object["press"] as? Int { return .press(number) }
        if let seconds = object["wait"] as? Double { return .wait(seconds) }
        if let label = object["element"] as? String { return .element(label) }
        return nil
    }
}

public struct IOSControl {
    public let object: NSObject
    public let frame: CGRect
    public let label: String

    var layoutKey: (CGFloat, CGFloat) {
        (frame.minY.rounded(), frame.minX.rounded())
    }
}

@MainActor
public enum IOSControls {
    public static func actions() -> [IOSControl] {
        inLayoutOrder(accessibleElements().filter { $0.object.accessibilityTraits.contains(.button) && !$0.object.accessibilityTraits.contains(.notEnabled) })
    }

    public static func element(labeled label: String) -> IOSControl? {
        inLayoutOrder(accessibleElements().filter { $0.label == label }).first
    }

    private static func accessibleElements() -> [IOSControl] {
        var found: [IOSControl] = []
        for window in visibleWindows() {
            collectAccessible(modalRoot(in: window) ?? window, into: &found, depth: 0)
        }
        return found
    }

    public static func textInputs() -> [UIView] {
        var found: [UIView] = []
        for window in visibleWindows() {
            collectTextInputs(modalRoot(in: window) ?? window, into: &found)
        }
        return found.sorted { first, second in
            let a = first.convert(first.bounds, to: nil)
            let b = second.convert(second.bounds, to: nil)
            return (a.minY.rounded(), a.minX.rounded()) < (b.minY.rounded(), b.minX.rounded())
        }
    }

    public static func describe() -> String {
        actions().enumerated().map { index, control in
            "action \(index): \(control.label) at \(Int(control.frame.midX)),\(Int(control.frame.midY))"
        }.joined(separator: "\n")
    }

    private static func visibleWindows() -> [UIWindow] {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .filter { !$0.isHidden && $0.alpha > 0 }
    }

    public static func uiControl(at point: CGPoint) -> UIControl? {
        for window in visibleWindows().reversed() {
            var view = window.hitTest(window.convert(point, from: nil), with: nil)
            while let current = view {
                if let control = current as? UIControl { return control }
                view = current.superview
            }
        }
        return nil
    }

    private static func modalRoot(in view: UIView) -> UIView? {
        guard !view.isHidden, view.alpha > 0 else { return nil }
        var found: UIView? = view.accessibilityViewIsModal ? view : nil
        for subview in view.subviews {
            if let modal = modalRoot(in: subview) {
                found = modal
            }
        }
        return found
    }

    private static func inLayoutOrder(_ controls: [IOSControl]) -> [IOSControl] {
        var seen = Set<ObjectIdentifier>()
        return controls
            .filter { seen.insert(ObjectIdentifier($0.object)).inserted }
            .filter { $0.frame.width > 0 && $0.frame.height > 0 }
            .sorted { $0.layoutKey < $1.layoutKey }
    }

    private static func collectAccessible(_ object: NSObject, into found: inout [IOSControl], depth: Int) {
        guard depth < 200, !object.accessibilityElementsHidden else { return }
        if let view = object as? UIView, view.isHidden || view.alpha == 0 { return }
        if object.isAccessibilityElement {
            found.append(IOSControl(object: object, frame: object.accessibilityFrame, label: object.accessibilityLabel ?? ""))
        }
        for child in accessibleChildren(of: object) {
            collectAccessible(child, into: &found, depth: depth + 1)
        }
    }

    private static func accessibleChildren(of object: NSObject) -> [NSObject] {
        if let elements = object.accessibilityElements {
            return elements.compactMap { $0 as? NSObject }
        }
        let count = object.accessibilityElementCount()
        if count != NSNotFound, count > 0 {
            return (0..<count).compactMap { object.accessibilityElement(at: $0) as? NSObject }
        }
        if let view = object as? UIView {
            return view.subviews
        }
        return []
    }

    private static func collectTextInputs(_ view: UIView, into found: inout [UIView]) {
        guard !view.isHidden, view.alpha > 0 else { return }
        if view is UITextField || (view as? UITextView)?.isEditable == true {
            found.append(view)
            return
        }
        for subview in view.subviews {
            collectTextInputs(subview, into: &found)
        }
    }
}

@MainActor
public final class IOSDriver {
    private let results: URL
    private let steps: [IOSStep]
    private let isBusy: @MainActor () -> Bool
    private let settleDelay: Duration
    private var lines: [String] = []

    public init(results: URL, steps: [IOSStep], settleDelay: Duration = .milliseconds(900), isBusy: @escaping @MainActor () -> Bool = { false }) {
        self.results = results
        self.steps = steps
        self.settleDelay = settleDelay
        self.isBusy = isBusy
        try? FileManager.default.createDirectory(at: results, withIntermediateDirectories: true)
    }

    public static func fromEnvironment(isBusy: @escaping @MainActor () -> Bool = { false }) -> IOSDriver? {
        let environment = ProcessInfo.processInfo.environment
        guard let stepsText = environment["PAPER_PLANE_STEPS"], let steps = IOSStep.decodeList(stepsText) else { return nil }
        let documents = URL(fileURLWithPath: NSHomeDirectory()).appending(path: "Documents")
        let results = documents.appending(path: environment["PAPER_PLANE_RESULTS"] ?? "results")
        return IOSDriver(results: results, steps: steps, isBusy: isBusy)
    }

    public func run() async {
        await settle()
        await frame(0)
        for (index, step) in steps.enumerated() {
            let outcome = perform(step)
            record("step \(index + 1): \(outcome)")
            await settle()
            await frame(index + 1)
        }
        record("steps done")
    }

    private func perform(_ step: IOSStep) -> String {
        switch step {
        case .press(let number):
            let actions = IOSControls.actions()
            guard actions.indices.contains(number) else { return "no action \(number) among \(actions.count): \(IOSControls.describe())" }
            return activate(actions[number])
        case .element(let label):
            guard let control = IOSControls.element(labeled: label) else { return "no element labeled \(label)" }
            return activate(control)
        case .type(let number, let text):
            guard let input = textInput(number) else { return "no text field \(number)" }
            return type(text, into: input)
        case .submit(let number):
            guard let input = textInput(number) else { return "no text field \(number)" }
            guard input.becomeFirstResponder() else { return "text field \(number) refused focus" }
            (input as? UIKeyInput)?.insertText("\n")
            input.resignFirstResponder()
            return "submitted"
        case .wait:
            return "waited"
        }
    }

    private func activate(_ control: IOSControl) -> String {
        if control.object.accessibilityActivate() { return "pressed \(control.label)" }
        if let target = IOSControls.uiControl(at: control.object.accessibilityActivationPoint) {
            target.sendActions(for: .primaryActionTriggered)
            target.sendActions(for: .touchUpInside)
            return "pressed \(control.label)"
        }
        return "activation refused by \(control.label)"
    }

    private func textInput(_ number: Int) -> UIView? {
        let inputs = IOSControls.textInputs()
        return inputs.indices.contains(number) ? inputs[number] : nil
    }

    private func type(_ text: String, into input: UIView) -> String {
        guard input.becomeFirstResponder(), let keyInput = input as? (UIView & UITextInput) else { return "text field refused focus" }
        if let all = keyInput.textRange(from: keyInput.beginningOfDocument, to: keyInput.endOfDocument) {
            keyInput.selectedTextRange = all
        }
        if text.isEmpty {
            keyInput.deleteBackward()
        }
        for character in text {
            keyInput.insertText(String(character))
        }
        input.resignFirstResponder()
        return "typed \(text.count) characters"
    }

    private func settle() async {
        try? await Task.sleep(for: settleDelay)
        let deadline = ContinuousClock.now + .seconds(5)
        while isBusy(), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
        }
        try? await Task.sleep(for: .milliseconds(100))
    }

    private func frame(_ number: Int) async {
        let acknowledgement = results.appending(path: "shot-\(number)")
        record("frame \(number)")
        let deadline = ContinuousClock.now + .seconds(30)
        while !FileManager.default.fileExists(atPath: acknowledgement.path), ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(20))
        }
    }

    private func record(_ line: String) {
        lines.append(line)
        try? Data((lines.joined(separator: "\n") + "\n").utf8).write(to: results.appending(path: "driver.txt"), options: .atomic)
    }
}
#endif
