import Engine
import EngineSwiftUI
import SwiftUI
import ViewSnapshot

@MainActor
public final class LiveProgram {
    public let session: ProgramSession
    public let model: ProgramModel
    private let live: LiveSnapshot
    public let build: Duration

    public init?(_ compiled: CompiledProgram) {
        let buildStart = ContinuousClock.now
        let session = ProgramSession(compiled)
        guard case .rendered(let first) = session.outcome else {
            _ = session.close()
            return nil
        }
        build = buildStart.duration(to: .now)
        let model = ProgramModel(node: first) { events in
            if case .rendered(let view) = await session.handle(events) { return view }
            return nil
        }
        let view = ProgramView(model: model) { control, identity in
            let kind: ControlKind = identity.isAction ? .action : .binding
            return AnyView(control.background(FrameReporter(ControlKey(kind: kind, number: identity.id))))
        }
        self.session = session
        self.model = model
        live = LiveSnapshot(view) { step, frames in
            model.node.flatMap { engineControlKey(for: step, in: $0) }.flatMap { frames.frames[$0] }
        }
    }

    public var firstFrame: Duration {
        build + live.firstDraw
    }

    public func perform(_ step: InteractionStep) -> Bool {
        live.perform(step)
    }

    public func image() -> Data? {
        live.image()
    }

    public func waitUntilIdle(limit: Duration = .seconds(30)) async -> Bool {
        let deadline = ContinuousClock.now + limit
        while !model.isIdle, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
        return model.isIdle
    }

    public func measure(_ step: InteractionStep, limit: Duration = .seconds(30)) async -> InteractionTiming? {
        let model = model
        return await live.measure(step, limit: limit) { !model.isIdle }
    }

    public func finish() -> LeakReport {
        live.finish()
        return session.close()
    }
}

public func engineControlKey(for step: InteractionStep, in node: ViewNode) -> ControlKey? {
    switch step {
    case .press(let position):
        return actionID(at: position, in: node).map { ControlKey(kind: .action, number: $0) }
    case .toggle(let position, _):
        guard let binding = binding(at: position, in: node), binding.isBool, binding.isUnique else { return nil }
        return ControlKey(kind: .binding, number: binding.id)
    case .type(let position, _):
        guard let binding = binding(at: position, in: node), !binding.isBool, binding.isUnique else { return nil }
        return ControlKey(kind: .binding, number: binding.id)
    }
}

public func actionID(at position: Int, in root: ViewNode) -> Int? {
    var ids: [Int] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .action(let id)?: ids.append(id)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(root)
    return position < ids.count ? ids[position] : nil
}

public func bindingArguments(in root: ViewNode) -> [ViewArgument] {
    var found: [ViewArgument] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case let binding? where binding.isBinding: found.append(binding)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(root)
    return found
}

public func binding(at position: Int, in root: ViewNode) -> (id: Int, isBool: Bool, isUnique: Bool)? {
    let arguments = bindingArguments(in: root)
    guard position < arguments.count else { return nil }
    let ids = arguments.map { argument -> Int in
        switch argument {
        case .boolBinding(let id, _), .stringBinding(let id, _): id
        default: -1
        }
    }
    let id = ids[position]
    let isUnique = ids.filter { $0 == id }.count == 1
    if case .boolBinding = arguments[position] {
        return (id, true, isUnique)
    }
    return (id, false, isUnique)
}

extension ViewArgument {
    public var isBinding: Bool {
        switch self {
        case .boolBinding, .stringBinding: true
        default: false
        }
    }
}
