import EngineDiagnostics
import EngineResolve
import Foundation

@_exported import enum EngineVM.JSONValue
@_exported import struct EngineVM.JSONSyntaxError

public struct HostActionDeclaration: Sendable, Equatable {
    public var description: String?
    public var input: HostSchema
    public var output: HostSchema?
    public var requiresApproval: Bool

    public init(description: String? = nil, input: HostSchema, output: HostSchema? = nil, requiresApproval: Bool = true) {
        self.description = description
        self.input = input
        self.output = output
        self.requiresApproval = requiresApproval
    }

    var json: JSONValue {
        var members: [String: JSONValue] = ["input": input.json, "requiresApproval": .bool(requiresApproval)]
        members["description"] = description.map(JSONValue.string)
        members["output"] = output?.json
        return .object(members)
    }
}

public struct HostManifest: Sendable, Equatable {
    public let types: [String: HostSchema]
    public let data: [String: HostSchema]
    public let actions: [String: HostActionDeclaration]

    public init(types: [String: HostSchema] = [:], data: [String: HostSchema] = [:], actions: [String: HostActionDeclaration] = [:]) throws {
        self.types = types
        self.data = data
        self.actions = actions
        try checkReferences()
    }

    public init(json: String) throws {
        try self.init(json: Data(json.utf8))
    }

    public init(json: Data) throws {
        guard let parsed = try? JSONValue(parsing: json) else { throw HostManifestError(path: "manifest", problem: "is not valid JSON") }
        var reader = try ManifestObjectReader(parsed, path: "manifest")
        let types = try Self.schemas(reader.take("types"), path: "types")
        let data = try Self.schemas(reader.take("data"), path: "data")
        let actions = try Self.actions(reader.take("actions"))
        try reader.finish()
        try self.init(types: types, data: data, actions: actions)
    }

    public var json: JSONValue {
        .object([
            "types": .object(types.mapValues(\.json)),
            "data": .object(data.mapValues(\.json)),
            "actions": .object(actions.mapValues(\.json)),
        ])
    }

    private static func schemas(_ value: JSONValue?, path: String) throws -> [String: HostSchema] {
        guard let value else { return [:] }
        guard let members = value.object else { throw HostManifestError(path: path, problem: "is not an object") }
        var schemas: [String: HostSchema] = [:]
        for (name, member) in members {
            schemas[name] = try HostSchema(json: member, path: "\(path).\(name)")
        }
        return schemas
    }

    private static func actions(_ value: JSONValue?) throws -> [String: HostActionDeclaration] {
        guard let value else { return [:] }
        guard let members = value.object else { throw HostManifestError(path: "actions", problem: "is not an object") }
        var actions: [String: HostActionDeclaration] = [:]
        for (name, member) in members {
            let path = "actions.\(name)"
            var reader = try ManifestObjectReader(member, path: path)
            guard let input = reader.take("input") else { throw HostManifestError(path: path, problem: "has no input") }
            let output = try reader.take("output").map { try HostSchema(json: $0, path: "\(path).output") }
            actions[name] = HostActionDeclaration(
                description: try reader.text("description"),
                input: try HostSchema(json: input, path: "\(path).input"),
                output: output,
                requiresApproval: try reader.flag("requiresApproval") ?? true
            )
            try reader.finish()
        }
        return actions
    }

    private func checkReferences() throws {
        var written = types.map { ("types.\($0.key)", $0.value) } + data.map { ("data.\($0.key)", $0.value) }
        for (name, action) in actions {
            written.append(("actions.\(name).input", action.input))
            if let output = action.output { written.append(("actions.\(name).output", output)) }
        }
        for (path, schema) in written.sorted(by: { $0.0 < $1.0 }) {
            if let missing = schema.directReferences.first(where: { types[$0] == nil }) {
                throw HostManifestError(path: path, problem: "refers to the type \"\(missing)\", which types does not declare")
            }
        }
        for name in types.keys.sorted() where isOnlyAReferenceToItself(name) {
            throw HostManifestError(path: "types.\(name)", problem: "refers only to itself")
        }
    }

    private func isOnlyAReferenceToItself(_ name: String) -> Bool {
        var visited: Set<String> = [name]
        var current = types[name]
        while case .reference(let next)? = current?.kind {
            guard visited.insert(next).inserted else { return true }
            current = types[next]
        }
        return false
    }
}

public enum HostContractPart: Sendable, Equatable {
    case data
    case input
    case output
}

public struct HostContractViolation: Sendable, Equatable {
    public let name: String
    public let part: HostContractPart
    public let path: String
    public let problem: String

    init(name: String, part: HostContractPart, _ violation: HostSchemaViolation) {
        self.name = boundedContractText(name)
        self.part = part
        path = violation.path
        problem = violation.problem
    }
}

extension HostManifest {
    func dataViolation(_ data: Data, forKey key: String) -> HostContractViolation? {
        guard let schema = self.data[key] else { return nil }
        return violation(in: data, against: schema).map { HostContractViolation(name: key, part: .data, $0) }
    }

    func outputViolation(_ reply: Data, of action: String) -> HostContractViolation? {
        guard let schema = actions[action]?.output else { return nil }
        return violation(in: reply, against: schema).map { HostContractViolation(name: action, part: .output, $0) }
    }

    func checkedInput(_ payload: Data, for action: String, against schema: HostSchema) -> Result<Data, HostContractRefusal> {
        func refused(_ violation: HostSchemaViolation) -> Result<Data, HostContractRefusal> {
            .failure(HostContractRefusal(violation: HostContractViolation(name: action, part: .input, violation)))
        }
        guard let parsed = try? JSONValue(parsing: payload) else {
            return refused(HostSchemaViolation(path: "", problem: "is not valid JSON"))
        }
        if let violation = HostSchemaChecker(types: types, refusesUndeclaredProperties: true).violation(in: parsed, against: schema) {
            return refused(violation)
        }
        return .success(parsed.data())
    }

    private func violation(in data: Data, against schema: HostSchema) -> HostSchemaViolation? {
        guard let parsed = try? JSONValue(parsing: data) else {
            return HostSchemaViolation(path: "", problem: "is not valid JSON")
        }
        return HostSchemaChecker(types: types, refusesUndeclaredProperties: false).violation(in: parsed, against: schema)
    }
}

struct HostContractRefusal: Error {
    let violation: HostContractViolation
}

private let maximumSuggestedNames = 20
private let maximumContractDiagnostics = 20

extension HostManifest {
    func diagnostics(for names: [LiteralCapabilityName], map: SourceMap) -> [Diagnostic] {
        var reported: Set<Int32> = []
        var diagnostics: [Diagnostic] = []
        for name in names where diagnostics.count < maximumContractDiagnostics && !reported.contains(name.offset) {
            guard let problem = problem(with: name) else { continue }
            reported.insert(name.offset)
            diagnostics.append(Diagnostic(code: .unknownName, position: map.position(atUTF8Offset: name.offset), item: problem.item, alternative: problem.alternative))
        }
        return diagnostics
    }

    private func problem(with name: LiteralCapabilityName) -> (item: String, alternative: String)? {
        switch name.use {
        case .data:
            guard data[name.text] == nil else { return nil }
            return ("host data \"\(boundedContractText(name.text))\", which the host does not declare", suggestion(for: name.text, among: data.keys, kind: "data"))
        case .call:
            guard let action = actions[name.text] else { return undeclaredAction(name.text) { $0.output != nil } }
            guard action.output == nil else { return nil }
            return ("Host.call of \"\(name.text)\", an action that returns nothing", "write try await Host.emit(\"\(name.text)\", payload: text)")
        case .event:
            guard let action = actions[name.text] else { return undeclaredAction(name.text) { $0.output == nil } }
            guard action.output != nil else { return nil }
            return ("Host.emit of \"\(name.text)\", an action that returns a value", "write try await Host.call(\"\(name.text)\", payload: data)")
        }
    }

    private func undeclaredAction(_ name: String, where matches: (HostActionDeclaration) -> Bool) -> (item: String, alternative: String) {
        let names = actions.filter { matches($0.value) }.keys
        return ("host action \"\(boundedContractText(name))\", which the host does not declare", suggestion(for: name, among: names, kind: "actions of this kind"))
    }

    private func suggestion(for name: String, among declared: some Collection<String>, kind: String) -> String {
        guard !declared.isEmpty else { return "the host declares no \(kind)" }
        let nearest = declared.map { (name: $0, distance: editDistance(name, $0)) }
            .sorted { ($0.distance, $0.name) < ($1.distance, $1.name) }
        return "use one of \(nearest.prefix(maximumSuggestedNames).map { "\"\($0.name)\"" }.joined(separator: ", "))"
    }
}

private func editDistance(_ first: String, _ second: String) -> Int {
    let columns = Array(second.prefix(maximumContractNameLength))
    var previous = Array(0...columns.count)
    for (row, character) in first.prefix(maximumContractNameLength).enumerated() {
        var current = [row + 1]
        for (column, other) in columns.enumerated() {
            current.append(min(previous[column + 1] + 1, current[column] + 1, previous[column] + (character == other ? 0 : 1)))
        }
        previous = current
    }
    return previous[columns.count]
}

private let maximumContractNameLength = 64
