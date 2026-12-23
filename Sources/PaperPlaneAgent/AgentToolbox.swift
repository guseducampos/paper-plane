import Engine
import Foundation

public struct AgentToolboxError: Error, Sendable, Equatable, CustomStringConvertible {
    public let action: String
    public let problem: String

    public var description: String { "\(action): \(problem)" }
}

public struct AgentActivity: Sendable, Equatable {
    public enum Result: Sendable, Equatable {
        case delivered
        case returned(JSONValue)
        case failed(String)
        case declined
    }

    public let action: String
    public let input: JSONValue
    public let result: Result

    var shortened: AgentActivity {
        let leftOut = JSONValue.string("left out because it is too large")
        let shortInput = input.data().count > maximumShortenedInputBytes ? leftOut : input
        guard case .returned = result else { return AgentActivity(action: action, input: shortInput, result: result) }
        return AgentActivity(action: action, input: shortInput, result: .returned(leftOut))
    }

    var json: JSONValue {
        var members: [String: JSONValue] = ["action": .string(action), "input": input]
        switch result {
        case .delivered: break
        case .returned(let value): members["result"] = value
        case .failed(let message): members["failure"] = .string(message)
        case .declined: members["failure"] = .string("the user declined")
        }
        return .object(members)
    }
}

private let maximumRememberedActivities = 32
private let maximumShortenedInputBytes = 256
private let maximumFailureLength = 200

public final class AgentToolbox: HostProvider, @unchecked Sendable {
    public typealias Tool = @Sendable (HostCall) async throws -> JSONValue
    public typealias Approval = @Sendable (HostCall) async -> Bool

    public let manifest: HostManifest
    public let data: HostDataFeed
    private let tools: [String: Tool]
    private let approval: Approval
    private let observer: @Sendable (HostAction) -> Void
    private let lock = NSLock()
    private var activities: [AgentActivity] = []

    public init(
        manifest: HostManifest,
        data: HostDataFeed = HostDataFeed(),
        tools: [String: Tool] = [:],
        approve approval: @escaping Approval = { _ in false },
        onAction observer: @escaping @Sendable (HostAction) -> Void = { _ in }
    ) throws {
        if let unknown = tools.keys.filter({ manifest.actions[$0] == nil }).min() {
            throw AgentToolboxError(action: unknown, problem: "has a tool, but the manifest does not declare it")
        }
        if let missing = manifest.actions.filter({ $0.value.output != nil && tools[$0.key] == nil }).keys.min() {
            throw AgentToolboxError(action: missing, problem: "returns a value, but has no tool")
        }
        self.manifest = manifest
        self.data = data
        self.tools = tools
        self.approval = approval
        self.observer = observer
    }

    public func capabilities(hostLimits: HostLimits = HostLimits(), dataLimits: HostDataLimits = HostDataLimits()) -> CapabilityAccess {
        var access = CapabilityAccess()
        access.hostData = .granted(data, limits: dataLimits)
        access.host = .granted(self, limits: hostLimits)
        access.manifest = manifest
        return access
    }

    public var recentActivity: [AgentActivity] {
        lock.withLock { activities }
    }

    func takeActivity() -> [AgentActivity] {
        lock.withLock {
            defer { activities = [] }
            return activities
        }
    }

    func restoreActivity(_ taken: [AgentActivity]) {
        lock.withLock { activities = Array((taken + activities).suffix(maximumRememberedActivities)) }
    }

    public func approve(_ call: HostCall) async -> Bool {
        let isApproved = await approval(call)
        if !isApproved { record(AgentActivity(action: call.name, input: call.input, result: .declined)) }
        return isApproved
    }

    public func respond(to call: HostCall) async throws -> Data {
        guard let tool = tools[call.name] else { throw HostCapabilityFailure.unavailable }
        return try await run(tool, for: call).data()
    }

    public func perform(_ action: HostAction) async throws {
        observer(action)
        guard case .emit(let name, let payload) = action else { return }
        let call = HostCall(name: name, payload: Data(payload.utf8))
        guard let tool = tools[name] else {
            record(AgentActivity(action: name, input: call.input, result: .delivered))
            return
        }
        _ = try await run(tool, for: call)
    }

    private func run(_ tool: Tool, for call: HostCall) async throws -> JSONValue {
        do {
            let value = try await tool(call)
            let isEvent = manifest.actions[call.name]?.output == nil
            record(AgentActivity(action: call.name, input: call.input, result: isEvent ? .delivered : .returned(value)))
            return value
        } catch {
            record(AgentActivity(action: call.name, input: call.input, result: .failed(String(error.localizedDescription.prefix(maximumFailureLength)))))
            throw error
        }
    }

    private func record(_ activity: AgentActivity) {
        lock.withLock {
            activities.append(activity)
            activities.removeFirst(max(activities.count - maximumRememberedActivities, 0))
        }
    }
}
