import Engine

private let namesTakenByTheSDK: Set<String> = [
    "Action", "Angle", "Animation", "Any", "Array", "Axis", "Binding", "Bool", "Button", "Calendar", "Canvas", "Capabilities", "Capsule", "Character",
    "Chart", "Circle", "Color", "Content", "ContentView", "Data", "Date", "Dictionary", "Divider", "Double", "Duration", "Edge", "Ellipse", "Environment",
    "Error", "Event", "Font", "ForEach", "Form", "Form", "Gauge", "Gradient", "Grid", "Group", "Host", "HostData", "HostFailure", "Image", "Int", "Label",
    "Layout", "Link", "List", "Location", "Locale", "Material", "Menu", "Model", "Never", "Optional", "Path", "Picker", "Rectangle", "Result", "Scene",
    "Section", "Self", "Sequence", "Set", "Shape", "Slider", "Spacer", "State", "Stepper", "String", "Tab", "Table", "Task", "Text", "Theme", "TimeZone",
    "Timer", "Toggle", "Transaction", "Transition", "Type", "URL", "UUID", "Unit", "View", "Void", "Window",
]

private let swiftKeywords: Set<String> = [
    "as", "associatedtype", "break", "case", "catch", "class", "continue", "default", "defer", "deinit", "do", "else", "enum", "extension", "fallthrough",
    "false", "fileprivate", "for", "func", "guard", "if", "import", "in", "init", "inout", "internal", "is", "let", "nil", "operator", "precedencegroup",
    "private", "protocol", "public", "repeat", "rethrows", "return", "self", "static", "struct", "subscript", "super", "switch", "throw", "throws", "true",
    "try", "typealias", "var", "where", "while",
]

struct ContractTypes {
    private(set) var declarations: [String] = []
    private let types: [String: HostSchema]
    private var typeNames: [String: String] = [:]
    private var usedNames = namesTakenByTheSDK
    private var typesBeingRead: Set<String> = []

    init(types: [String: HostSchema]) {
        self.types = types
        for (name, schema) in types.sorted(by: { $0.key < $1.key }) {
            if case .object = schema.kind { typeNames[name] = unusedTypeName(for: name) }
        }
        for (name, schema) in types.sorted(by: { $0.key < $1.key }) {
            guard case .object(let properties, let required) = schema.kind, let typeName = typeNames[name] else { continue }
            declare(typeName, properties, required: required, description: schema.description, reference: name)
        }
    }

    mutating func typeName(for schema: HostSchema, suggested: String) -> String? {
        guard let base = baseTypeName(for: schema, suggested: suggested) else { return nil }
        return isNullable(schema) ? "\(base)?" : base
    }

    private mutating func baseTypeName(for schema: HostSchema, suggested: String) -> String? {
        switch schema.kind {
        case .any: return nil
        case .boolean: return "Bool"
        case .integer: return "Int"
        case .number: return "Double"
        case .string: return "String"
        case .array(let items): return typeName(for: items, suggested: "\(suggested)Item").map { "[\($0)]" }
        case .dictionary(let values): return typeName(for: values, suggested: "\(suggested)Value").map { "[String: \($0)]" }
        case .object(let properties, let required):
            let name = unusedTypeName(for: suggested)
            declare(name, properties, required: required, description: schema.description, reference: nil)
            return name
        case .reference(let name):
            if let declared = typeNames[name] { return declared }
            guard let target = types[name], typesBeingRead.insert(name).inserted else { return nil }
            defer { typesBeingRead.remove(name) }
            return baseTypeName(for: target, suggested: name)
        }
    }

    private mutating func declare(_ name: String, _ properties: [String: HostSchema], required: Set<String>, description: String?, reference: String?) {
        let keys = properties.keys.sorted()
        let swiftNames = propertyNames(for: keys)
        var fields: [String] = []
        var codingKeys: [String] = []
        var omitted: [String] = []
        for key in keys {
            guard let schema = properties[key], let swiftName = swiftNames[key] else { continue }
            if let reference, embeds(schema, reference) {
                omitted.append(key)
                continue
            }
            guard let type = typeName(for: schema, suggested: name + typeCase(key)) else {
                omitted.append(key)
                continue
            }
            let isOptional = !required.contains(key) || type.hasSuffix("?")
            let written = isOptional ? "var \(swiftName): \(type.hasSuffix("?") ? type : type + "?") = nil" : "let \(swiftName): \(type)"
            fields.append("    \(written)\(note(on: schema))")
            codingKeys.append(swiftName == key ? "        case \(swiftName)" : "        case \(swiftName) = \"\(escaped(key))\"")
        }
        let isIdentifiable = required.contains("id") && isHashableIdentifier(properties["id"])
        var lines = description.map { ["// \(singleLine($0))"] } ?? []
        lines += omitted.map { "// \"\(singleLine($0))\" is not declared here: it has no Swift type in a card" }
        lines.append("struct \(name): Codable, Equatable\(isIdentifiable ? ", Identifiable" : "") {")
        lines += fields
        if swiftNames.contains(where: { $0.key != $0.value && !omitted.contains($0.key) }) {
            lines += ["", "    enum CodingKeys: String, CodingKey {"] + codingKeys + ["    }"]
        }
        lines.append("}")
        declarations.append(lines.joined(separator: "\n"))
    }

    private func isHashableIdentifier(_ schema: HostSchema?) -> Bool {
        guard let schema, !schema.isNullable else { return false }
        switch schema.kind {
        case .string, .integer: return true
        default: return false
        }
    }

    private func isNullable(_ schema: HostSchema) -> Bool {
        var current: HostSchema? = schema
        var visited: Set<String> = []
        while let written = current {
            if written.isNullable { return true }
            guard case .reference(let name) = written.kind, visited.insert(name).inserted else { return false }
            current = types[name]
        }
        return false
    }

    private func embeds(_ schema: HostSchema, _ name: String) -> Bool {
        var visited: Set<String> = []
        func contains(_ schema: HostSchema) -> Bool {
            switch schema.kind {
            case .reference(let next):
                if next == name { return true }
                guard visited.insert(next).inserted, let target = types[next] else { return false }
                return contains(target)
            case .object(let properties, _): return properties.values.contains(where: contains)
            case .any, .boolean, .integer, .number, .string, .array, .dictionary: return false
            }
        }
        return contains(schema)
    }

    private func note(on schema: HostSchema) -> String {
        var notes = schema.description.map { [singleLine($0)] } ?? []
        if case .string(let allowed) = schema.kind, !allowed.isEmpty {
            notes.append("one of \(allowed.map { "\"\(escaped($0))\"" }.joined(separator: ", "))")
        }
        return notes.isEmpty ? "" : "  // \(notes.joined(separator: "; "))"
    }

    private func propertyNames(for keys: [String]) -> [String: String] {
        var used: Set<String> = []
        var names: [String: String] = [:]
        for key in keys where isPlainIdentifier(key) {
            names[key] = key
            used.insert(key)
        }
        for key in keys where names[key] == nil {
            let words = typeCase(key)
            let base = words.isEmpty || words.first?.isNumber == true ? "value\(words)" : words.prefix(1).lowercased() + words.dropFirst()
            let safe = swiftKeywords.contains(base) ? "\(base)Value" : base
            var candidate = safe
            var number = 2
            while !used.insert(candidate).inserted {
                candidate = "\(safe)\(number)"
                number += 1
            }
            names[key] = candidate
        }
        return names
    }

    private mutating func unusedTypeName(for text: String) -> String {
        let words = typeCase(text)
        let base = words.isEmpty || words.first?.isNumber == true ? "Value\(words)" : words
        let safe = usedNames.contains(base) ? "\(base)Info" : base
        var candidate = safe
        var number = 2
        while !usedNames.insert(candidate).inserted {
            candidate = "\(safe)\(number)"
            number += 1
        }
        return candidate
    }
}

func typeCase(_ text: String) -> String {
    text.split { !isIdentifierCharacter($0) || $0 == "_" }
        .map { $0.prefix(1).uppercased() + $0.dropFirst() }
        .joined()
}

func singleLine(_ text: String) -> String {
    text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
}

func escaped(_ text: String) -> String {
    var result = ""
    for scalar in text.unicodeScalars {
        switch scalar {
        case "\\": result += "\\\\"
        case "\"": result += "\\\""
        case "\n": result += "\\n"
        case "\r": result += "\\r"
        case "\t": result += "\\t"
        case let scalar where scalar.value < 0x20: result += "\\u{\(String(scalar.value, radix: 16))}"
        default: result.unicodeScalars.append(scalar)
        }
    }
    return result
}

private func isIdentifierCharacter(_ character: Character) -> Bool {
    character.isASCII && (character.isLetter || character.isNumber || character == "_")
}

private func isPlainIdentifier(_ text: String) -> Bool {
    guard let first = text.first, !first.isNumber, text != "_" else { return false }
    return text.allSatisfy(isIdentifierCharacter) && !swiftKeywords.contains(text)
}
