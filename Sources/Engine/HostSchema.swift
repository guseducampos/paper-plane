import Foundation

public struct HostManifestError: Error, Sendable, Equatable, CustomStringConvertible {
    public let path: String
    public let problem: String

    public var description: String { "\(path): \(problem)" }
}

public struct HostSchemaViolation: Sendable, Equatable {
    public let path: String
    public let problem: String

    init(path: String, problem: String) {
        self.path = path.isEmpty ? "the value" : boundedContractText(path)
        self.problem = boundedContractText(problem)
    }
}

private let maximumContractTextLength = 200

func boundedContractText(_ text: String) -> String {
    text.count > maximumContractTextLength ? text.prefix(maximumContractTextLength) + "…" : text
}

public struct HostSchema: Sendable, Equatable {
    public indirect enum Kind: Sendable, Equatable {
        case any
        case boolean
        case integer
        case number
        case string(allowed: [String])
        case array(HostSchema)
        case dictionary(HostSchema)
        case object(properties: [String: HostSchema], required: Set<String>)
        case reference(String)
    }

    public var kind: Kind
    public var isNullable: Bool
    public var description: String?

    public init(_ kind: Kind, isNullable: Bool = false, description: String? = nil) {
        self.kind = kind
        self.isNullable = isNullable
        self.description = description
    }
}

private let maximumSchemaNesting = 32

extension HostSchema {
    init(json: JSONValue, path: String, depth: Int = 0) throws {
        guard depth < maximumSchemaNesting else { throw HostManifestError(path: path, problem: "is nested more than \(maximumSchemaNesting) levels deep") }
        var reader = try ManifestObjectReader(json, path: path)
        let description = try reader.text("description")
        let isMarkedNullable = try reader.flag("nullable") ?? false
        if let name = try reader.text("$ref") {
            try reader.finish()
            self.init(.reference(name), isNullable: isMarkedNullable, description: description)
            return
        }
        let (type, isNullableType) = try Self.typeName(reader.take("type"), path: path)
        let kind = try Self.kind(named: type, reader: &reader, path: path, depth: depth)
        try reader.finish()
        self.init(kind, isNullable: isMarkedNullable || isNullableType, description: description)
    }

    private static func typeName(_ value: JSONValue?, path: String) throws -> (name: String?, isNullable: Bool) {
        guard let value else { return (nil, false) }
        if let name = value.string { return (name, false) }
        let names = value.array?.compactMap(\.string) ?? []
        guard names.count == 2, names.count == value.array?.count, names.contains("null"), let name = names.first(where: { $0 != "null" }) else {
            throw HostManifestError(path: "\(path).type", problem: "takes one type name, or one type name and \"null\"")
        }
        return (name, true)
    }

    private static func kind(named type: String?, reader: inout ManifestObjectReader, path: String, depth: Int) throws -> Kind {
        switch type {
        case nil: return .any
        case "boolean": return .boolean
        case "integer": return .integer
        case "number": return .number
        case "string": return .string(allowed: try reader.texts("enum"))
        case "array":
            guard let items = reader.take("items") else { throw HostManifestError(path: path, problem: "is an array without items") }
            return .array(try HostSchema(json: items, path: "\(path).items", depth: depth + 1))
        case "object":
            return try objectKind(reader: &reader, path: path, depth: depth)
        case let other?:
            throw HostManifestError(path: "\(path).type", problem: "\"\(other)\" is not object, array, string, integer, number or boolean")
        }
    }

    private static func objectKind(reader: inout ManifestObjectReader, path: String, depth: Int) throws -> Kind {
        let additional = reader.take("additionalProperties")
        let written = reader.take("properties")
        let required = Set(try reader.texts("required"))
        if let additional, additional != .bool(false) {
            guard written == nil, required.isEmpty, additional.object != nil else {
                throw HostManifestError(path: "\(path).additionalProperties", problem: "takes a schema, on an object with no properties of its own")
            }
            return .dictionary(try HostSchema(json: additional, path: "\(path).additionalProperties", depth: depth + 1))
        }
        guard let members = (written ?? .object([:])).object else {
            throw HostManifestError(path: "\(path).properties", problem: "is not an object")
        }
        var properties: [String: HostSchema] = [:]
        for (name, value) in members {
            properties[name] = try HostSchema(json: value, path: "\(path).\(name)", depth: depth + 1)
        }
        if let missing = required.subtracting(properties.keys).min() {
            throw HostManifestError(path: "\(path).required", problem: "names \"\(missing)\", which properties does not declare")
        }
        return .object(properties: properties, required: required)
    }

    var json: JSONValue {
        var members: [String: JSONValue] = [:]
        members["description"] = description.map(JSONValue.string)
        if isNullable { members["nullable"] = .bool(true) }
        switch kind {
        case .any: break
        case .boolean: members["type"] = .string("boolean")
        case .integer: members["type"] = .string("integer")
        case .number: members["type"] = .string("number")
        case .string(let allowed):
            members["type"] = .string("string")
            if !allowed.isEmpty { members["enum"] = .array(allowed.map(JSONValue.string)) }
        case .array(let items):
            members["type"] = .string("array")
            members["items"] = items.json
        case .dictionary(let values):
            members["type"] = .string("object")
            members["additionalProperties"] = values.json
        case .object(let properties, let required):
            members["type"] = .string("object")
            members["properties"] = .object(properties.mapValues(\.json))
            if !required.isEmpty { members["required"] = .array(required.sorted().map(JSONValue.string)) }
        case .reference(let name):
            members["$ref"] = .string(name)
        }
        return .object(members)
    }

    var directReferences: [String] {
        switch kind {
        case .reference(let name): [name]
        case .array(let inner), .dictionary(let inner): inner.directReferences
        case .object(let properties, _): properties.values.flatMap(\.directReferences)
        case .any, .boolean, .integer, .number, .string: []
        }
    }
}

struct ManifestObjectReader {
    private var members: [String: JSONValue]
    private let path: String

    init(_ value: JSONValue, path: String) throws {
        guard let members = value.object else { throw HostManifestError(path: path, problem: "is not an object") }
        self.members = members
        self.path = path
    }

    mutating func take(_ key: String) -> JSONValue? {
        members.removeValue(forKey: key)
    }

    mutating func text(_ key: String) throws -> String? {
        guard let value = take(key) else { return nil }
        guard let text = value.string else { throw HostManifestError(path: "\(path).\(key)", problem: "is not a string") }
        return text
    }

    mutating func flag(_ key: String) throws -> Bool? {
        guard let value = take(key) else { return nil }
        guard let flag = value.bool else { throw HostManifestError(path: "\(path).\(key)", problem: "is not true or false") }
        return flag
    }

    mutating func texts(_ key: String) throws -> [String] {
        guard let value = take(key) else { return [] }
        let texts = value.array?.compactMap(\.string) ?? []
        guard !texts.isEmpty || value.array?.isEmpty == true, texts.count == value.array?.count else {
            throw HostManifestError(path: "\(path).\(key)", problem: "is not an array of strings")
        }
        return texts
    }

    func finish() throws {
        guard let unknown = members.keys.min() else { return }
        throw HostManifestError(path: "\(path).\(unknown)", problem: "is not supported here")
    }
}

struct HostSchemaChecker {
    let types: [String: HostSchema]
    let refusesUndeclaredProperties: Bool

    func violation(in value: JSONValue, against declared: HostSchema, path: String = "") -> HostSchemaViolation? {
        guard let schema = resolved(declared) else { return HostSchemaViolation(path: path, problem: "has an undeclared type") }
        if value.isNull {
            return schema.isNullable || schema.kind == .any ? nil : HostSchemaViolation(path: path, problem: "is null")
        }
        switch schema.kind {
        case .any:
            return nil
        case .boolean:
            return value.bool != nil ? nil : mismatch(path, "true or false")
        case .integer:
            return value.int != nil ? nil : mismatch(path, "a whole number")
        case .number:
            return value.double != nil ? nil : mismatch(path, "a number")
        case .string(let allowed):
            guard let text = value.string else { return mismatch(path, "a string") }
            return allowed.isEmpty || allowed.contains(text) ? nil : mismatch(path, "one of \(allowed.joined(separator: ", "))")
        case .array(let items):
            guard let elements = value.array else { return mismatch(path, "an array") }
            for (index, element) in elements.enumerated() {
                if let found = violation(in: element, against: items, path: "\(path)[\(index)]") { return found }
            }
            return nil
        case .dictionary(let values):
            guard let members = value.object else { return mismatch(path, "an object") }
            for (name, member) in members {
                if let found = violation(in: member, against: values, path: joined(path, name)) { return found }
            }
            return nil
        case .object(let properties, let required):
            return objectViolation(in: value, properties: properties, required: required, path: path)
        case .reference:
            return HostSchemaViolation(path: path, problem: "has an undeclared type")
        }
    }

    private func objectViolation(in value: JSONValue, properties: [String: HostSchema], required: Set<String>, path: String) -> HostSchemaViolation? {
        guard let members = value.object else { return mismatch(path, "an object") }
        if let missing = required.filter({ members[$0] == nil }).min() {
            return HostSchemaViolation(path: joined(path, missing), problem: "is missing")
        }
        if refusesUndeclaredProperties, let extra = members.keys.filter({ properties[$0] == nil }).min() {
            return HostSchemaViolation(path: joined(path, extra), problem: "is not declared")
        }
        for (name, schema) in properties {
            guard let member = members[name] else { continue }
            if member.isNull, !required.contains(name) { continue }
            if let found = violation(in: member, against: schema, path: joined(path, name)) { return found }
        }
        return nil
    }

    private func resolved(_ declared: HostSchema) -> HostSchema? {
        var schema = declared
        var remainingSteps = types.count
        while case .reference(let name) = schema.kind {
            guard remainingSteps > 0, let target = types[name] else { return nil }
            remainingSteps -= 1
            schema = HostSchema(target.kind, isNullable: schema.isNullable || target.isNullable)
        }
        return schema
    }

    private func mismatch(_ path: String, _ expected: String) -> HostSchemaViolation {
        HostSchemaViolation(path: path, problem: "is not \(expected)")
    }

    private func joined(_ path: String, _ name: String) -> String {
        path.isEmpty ? name : "\(path).\(name)"
    }
}
