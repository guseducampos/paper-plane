import AppKit
import Darwin
import Foundation
import WebKit

struct WebStep {
    enum Kind {
        case press
        case toggle
        case type(String)
    }

    let kind: Kind
    let index: Int

    var controlKind: String {
        if case .type = kind { return "binding" }
        if case .toggle = kind { return "binding" }
        return "action"
    }
}

func webSteps(fromJSON text: String) -> [WebStep]? {
    guard let items = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [Any] else { return nil }
    var steps: [WebStep] = []
    for item in items {
        if let index = item as? Int {
            steps.append(WebStep(kind: .press, index: index))
        } else if let object = item as? [String: Any], let index = object["toggle"] as? Int {
            steps.append(WebStep(kind: .toggle, index: index))
        } else if let object = item as? [String: Any], let index = object["type"] as? Int, let text = object["text"] as? String {
            steps.append(WebStep(kind: .type(text), index: index))
        } else {
            return nil
        }
    }
    return steps
}

struct WebHelper {
    let pid: pid_t
    let name: String
}

private typealias ResponsibleLookup = @convention(c) (pid_t) -> pid_t

private let responsiblePID: ResponsibleLookup? = {
    guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_get_pid_responsible_for_pid") else { return nil }
    return unsafeBitCast(symbol, to: ResponsibleLookup.self)
}()

func processPath(_ pid: pid_t) -> String? {
    var buffer = [CChar](repeating: 0, count: 4096)
    let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
    guard length > 0 else { return nil }
    return String(decoding: buffer.prefix(Int(length)).map { UInt8(bitPattern: $0) }, as: UTF8.self)
}

func allProcessIDs() -> [pid_t] {
    let count = proc_listallpids(nil, 0)
    guard count > 0 else { return [] }
    var pids = [pid_t](repeating: 0, count: Int(count) * 2)
    let filled = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.stride))
    return Array(pids.prefix(Int(max(filled, 0)))).filter { $0 > 0 }
}

func startedAtOrAfter(_ pid: pid_t, _ reference: timeval) -> Bool {
    guard let start = perfProcessStart(of: pid) else { return false }
    return start.tv_sec > reference.tv_sec || (start.tv_sec == reference.tv_sec && start.tv_usec >= reference.tv_usec)
}

func webKitHelpers(webContent: pid_t?) -> [WebHelper] {
    let own = getpid()
    let ownStart = perfProcessStart(of: own) ?? timeval()
    var found: [WebHelper] = []
    for pid in allProcessIDs() where pid != own {
        guard let path = processPath(pid), let range = path.range(of: "com.apple.WebKit.") else { continue }
        let name = String(path[range.upperBound...].prefix { $0 != "." && $0 != "/" })
        let isResponsible = responsiblePID.map { $0(pid) == own } ?? false
        let isOurContent = pid == webContent
        if isResponsible || isOurContent || startedAtOrAfter(pid, ownStart) {
            found.append(WebHelper(pid: pid, name: name))
        }
    }
    return found.sorted { $0.pid < $1.pid }
}

@MainActor
final class PageMessages: NSObject, WKScriptMessageHandler {
    var received: [[String: Any]] = []

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        received.append(body)
    }

    func take(kind: String) -> [String: Any]? {
        guard let index = received.firstIndex(where: { $0["kind"] as? String == kind }) else { return nil }
        return received.remove(at: index)
    }
}

enum HostFailure: Error, CustomStringConvertible {
    case timedOut(String)
    case noControl(String)
    case script(String)

    var description: String {
        switch self {
        case .timedOut(let what): "timed out waiting for \(what)"
        case .noControl(let what): "found no control for \(what)"
        case .script(let what): "script failed: \(what)"
        }
    }
}

private let deleteKeyCode: UInt16 = 51
private let waitLimit = 30.0

@MainActor
final class WebHost {
    let page: URL
    let size: CGSize
    let messages = PageMessages()
    let configuration: WKWebViewConfiguration
    let window: NSWindow
    var webView: WKWebView?
    var occlusionDetectionDisabled = false

    init(page: URL, size: CGSize) {
        self.page = page
        self.size = size
        configuration = WKWebViewConfiguration()
        configuration.userContentController.add(messages, name: "perf")
        configuration.suppressesIncrementalRendering = false
        let preferences = configuration.preferences
        for key in ["hiddenPageDOMTimerThrottlingEnabled", "pageVisibilityBasedProcessSuppressionEnabled", "hiddenPageCSSAnimationSuspensionEnabled"] {
            if preferences.responds(to: NSSelectorFromString("_set\(key.prefix(1).uppercased())\(key.dropFirst()):")) {
                preferences.setValue(false, forKey: key)
            }
        }
        window = NSWindow(contentRect: NSRect(x: -20000, y: -20000, width: size.width, height: size.height), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.animationBehavior = .none
    }

    func makeWebView() -> WKWebView {
        let view = WKWebView(frame: NSRect(origin: .zero, size: size), configuration: configuration)
        if view.responds(to: NSSelectorFromString("_setWindowOcclusionDetectionEnabled:")) {
            view.setValue(false, forKey: "windowOcclusionDetectionEnabled")
            occlusionDetectionDisabled = true
        }
        window.contentView = view
        window.setContentSize(size)
        window.orderFrontRegardless()
        webView = view
        return view
    }

    func load(_ view: WKWebView) {
        view.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent().deletingLastPathComponent())
    }

    func pump(until done: () -> Bool, what: String) throws -> Double {
        let deadline = Date(timeIntervalSinceNow: waitLimit)
        var last = ContinuousClock.now
        var longest = Duration.zero
        while !done() {
            guard Date() < deadline else { throw HostFailure.timedOut(what) }
            RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.001))
            let now = ContinuousClock.now
            longest = max(longest, last.duration(to: now))
            last = now
        }
        return perfMilliseconds(longest)
    }

    func waitForMessage(_ kind: String) throws -> (message: [String: Any], stall: Double) {
        var message: [String: Any]?
        let stall = try pump(until: {
            message = message ?? messages.take(kind: kind)
            return message != nil
        }, what: kind)
        return (message ?? [:], stall)
    }

    func evaluate(_ script: String) throws -> Any? {
        guard let view = webView else { throw HostFailure.script("no web view") }
        var result: Any?
        var finished = false
        var failure: String?
        view.evaluateJavaScript(script) { value, error in
            result = value
            failure = error.map { "\($0)" }
            finished = true
        }
        _ = try pump(until: { finished }, what: "script \(script)")
        if let failure { throw HostFailure.script("\(script): \(failure)") }
        return result
    }

    func settle() {
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
    }

    func windowPoint(forPageX x: Double, y: Double) -> NSPoint {
        guard let view = webView else { return .zero }
        let local = NSPoint(x: x, y: view.isFlipped ? y : view.bounds.height - y)
        return view.convert(local, to: nil)
    }

    @discardableResult
    func click(at point: NSPoint) -> ContinuousClock.Instant {
        var lastSent = ContinuousClock.now
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            lastSent = .now
            guard let event = NSEvent.mouseEvent(
                with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            ) else { continue }
            window.sendEvent(event)
        }
        return lastSent
    }

    func press(key: String, code: UInt16) {
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let event = NSEvent.keyEvent(
                with: type, location: .zero, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, characters: key, charactersIgnoringModifiers: key,
                isARepeat: false, keyCode: code
            ) else { continue }
            window.sendEvent(event)
        }
    }

    func controlCenter(_ step: WebStep) throws -> NSPoint {
        guard let rect = try evaluate("perfLocate('\(step.controlKind)', \(step.index))") as? [Double], rect.count == 4 else {
            throw HostFailure.noControl("\(step.controlKind) \(step.index)")
        }
        return windowPoint(forPageX: rect[0] + rect[2] / 2, y: rect[1] + rect[3] / 2)
    }

    func run(_ step: WebStep, number: Int) throws {
        settle()
        let center = try controlCenter(step)
        let start: ContinuousClock.Instant
        switch step.kind {
        case .press:
            _ = try evaluate("perfArm('click', 1)")
            settle()
            start = click(at: center)
        case .toggle:
            _ = try evaluate("perfArm('change', 1)")
            settle()
            start = click(at: center)
        case .type(let text):
            click(at: center)
            _ = try pump(until: { (try? evaluate("perfFocused('binding', \(step.index))")) as? Bool == true }, what: "focus")
            _ = try evaluate("perfSelectAll()")
            _ = try evaluate("perfArm('input', \(max(text.count, 1)))")
            settle()
            start = .now
            if text.isEmpty {
                press(key: "\u{7F}", code: deleteKeyCode)
            }
            for character in text {
                press(key: String(character), code: 0)
            }
        }
        let (report, hostStall) = try waitForMessage("painted")
        let total = perfMilliseconds(start.duration(to: .now))
        let pageEventToPaint = report["eventToPaint"] as? Double ?? -1
        let pageHandlerToLayout = report["handlerToLayout"] as? Double ?? -1
        let pageStall = report["longestGap"] as? Double ?? -1
        perfLine("step", Double(number), total, hostStall, pageEventToPaint, pageHandlerToLayout, pageStall)
        _ = try? evaluate("perfBlur()")
    }

    func usage(_ phase: String) {
        let content = (webView?.value(forKey: "_webProcessIdentifier") as? NSNumber).map { pid_t($0.int32Value) }
        var processes = [WebHelper(pid: getpid(), name: "Host")] + webKitHelpers(webContent: content)
        processes = processes.filter { perfUsage(of: $0.pid) != nil }
        var footprint = 0.0
        var peak = 0.0
        var processor = 0.0
        for process in processes {
            guard let usage = perfUsage(of: process.pid) else { continue }
            footprint += Double(usage.footprint)
            peak += Double(usage.peakFootprint)
            processor += usage.processorMilliseconds
            print("process_\(phase) \(process.name) \(process.pid) \(usage.footprint) \(usage.peakFootprint) \(String(format: "%.3f", usage.processorMilliseconds))")
        }
        perfLine("footprint_\(phase)", footprint)
        perfLine("peak_\(phase)", peak)
        perfLine("cpu_\(phase)", processor)
    }

    func showPage(prefix: String) throws {
        let setupStart = ContinuousClock.now
        let view = makeWebView()
        perfLine("\(prefix)webview_init", perfMilliseconds(setupStart.duration(to: .now)))
        let loadStart = ContinuousClock.now
        load(view)
        let (first, _) = try waitForMessage("first")
        perfLine("\(prefix)first", perfMilliseconds(loadStart.duration(to: .now)))
        perfLine("\(prefix)total", perfMilliseconds(setupStart.duration(to: .now)))
        perfLine("\(prefix)page_dcl", first["domContentLoaded"] as? Double ?? -1)
        perfLine("\(prefix)page_first", first["painted"] as? Double ?? -1)
    }

    func writeSnapshot(to path: String) throws {
        guard let view = webView else { return }
        var finished = false
        view.takeSnapshot(with: nil) { image, _ in
            if let image, let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
               let png = bitmap.representation(using: .png, properties: [:]) {
                FileManager.default.createFile(atPath: path, contents: png)
            }
            finished = true
        }
        _ = try pump(until: { finished }, what: "snapshot")
    }

    func closePage() {
        webView?.removeFromSuperview()
        window.contentView = nil
        webView = nil
    }
}

@MainActor
func runWebHost() -> Int32 {
    perfLine("start_to_main", perfMillisecondsSinceProcessStart())
    let arguments = CommandLine.arguments
    guard arguments.count == 4, let steps = webSteps(fromJSON: arguments[2]) else {
        FileHandle.standardError.write(Data("usage: webhost <index.html> <steps.json> <width>x<height>\n".utf8))
        return 2
    }
    let sizeParts = arguments[3].split(separator: "x").compactMap { Double($0) }
    guard sizeParts.count == 2 else { return 2 }
    let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "timing")
    defer { ProcessInfo.processInfo.endActivity(activity) }
    perfStartApplication()
    let host = WebHost(page: URL(fileURLWithPath: arguments[1]).standardizedFileURL, size: CGSize(width: sizeParts[0], height: sizeParts[1]))
    do {
        perfLine("before_show", perfMillisecondsSinceProcessStart())
        try host.showPage(prefix: "")
        perfLine("cold", perfMillisecondsSinceProcessStart())
        perfLine("window", Double(host.size.width), Double(host.size.height))
        perfLine("occlusion_detection_disabled", host.occlusionDetectionDisabled ? 1 : 0)
        var frameInterval: Double?
        _ = try host.pump(until: {
            frameInterval = (try? host.evaluate("perfFrameRate()")) as? Double
            return frameInterval != nil
        }, what: "frame interval")
        perfLine("frame_interval", frameInterval ?? -1)
        if let path = ProcessInfo.processInfo.environment["WEBHOST_FIRST_SNAPSHOT"] {
            try host.writeSnapshot(to: path)
        }
        host.usage("first")
        for (number, step) in steps.enumerated() {
            try host.run(step, number: number)
        }
        host.settle()
        if let path = ProcessInfo.processInfo.environment["WEBHOST_SNAPSHOT"] {
            try host.writeSnapshot(to: path)
        }
        host.usage("steps")
        host.closePage()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
        try host.showPage(prefix: "warm_")
        host.usage("warm")
        host.closePage()
    } catch {
        FileHandle.standardError.write(Data("\(error)\n".utf8))
        return 1
    }
    return 0
}

exit(MainActor.assumeIsolated { runWebHost() })
