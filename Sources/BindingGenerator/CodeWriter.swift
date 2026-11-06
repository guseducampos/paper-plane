private func literal(_ optional: String?) -> String {
    optional.map { "\"\($0)\"" } ?? "nil"
}

private func kindCase(_ kind: ParameterKind) -> String {
    ".\(kind.rawValue)"
}

public func writeAPITable(
    _ entries: [APIEntry],
    concreteMethods: [String: [String]],
    viewMemberNames: [String] = [],
    values: [String: [String]] = [:]
) -> String {
    let members = viewMemberNames.map { "\"\($0)\"" }.joined(separator: ", ")
    var output = "let swiftUIViewMemberNames: Set<String> = [\(members)]\n\n"
    output += "let swiftUIConcreteMethods: [String: Set<String>] = [\n"
    for type in concreteMethods.keys.sorted() {
        let names = (concreteMethods[type] ?? []).map { "\"\($0)\"" }.joined(separator: ", ")
        output += "    \"\(type)\": [\(names)],\n"
    }
    output += "]\n\nlet swiftUIValues: [String: [String]] = [\n"
    for type in values.keys.sorted() {
        let names = (values[type] ?? []).map { "\"\(unescaped($0))\"" }.joined(separator: ", ")
        output += "    \"\(type)\": [\(names)],\n"
    }
    output += "]\n\nlet swiftUIEntries: [ViewAPI] = [\n"
    for (index, entry) in entries.enumerated() {
        let parameters = entry.parameters.map { parameter in
            let hasDefault = parameter.defaultText != nil
            return "ViewAPIParameter(label: \(literal(parameter.label)), kind: \(kindCase(parameter.kind)), hasDefault: \(hasDefault), valueType: \(literal(parameter.valueType)))"
        }
        output += "    ViewAPI(id: \(index), owner: \"\(entry.owner)\", name: \"\(entry.name)\", "
        output += "isCallable: \(entry.isCallable), isText: \(entry.result == .text), isDisfavored: \(entry.isDisfavored), parameters: [\(parameters.joined(separator: ", "))]),\n"
    }
    output += "]\n"
    return output
}

private func argumentExpression(_ parameter: APIParameter, index: Int) -> String? {
    guard parameter.isSupported else { return nil }
    let accessor: String
    switch parameter.kind {
    case .string: accessor = "node.string(\(index))"
    case .localizedKey: accessor = "node.key(\(index))"
    case .action: return "{ tokens.perform(node.action(\(index))) }"
    case .double: accessor = "node.double(\(index))"
    case .cgFloat: accessor = "node.cgFloat(\(index))"
    case .int: accessor = "node.int(\(index))"
    case .bool: accessor = "node.bool(\(index))"
    case .boolBinding: accessor = "tokens.boolBinding(node, \(index))"
    case .stringBinding: accessor = "tokens.stringBinding(node, \(index))"
    case .viewBuilder: return "{ ChildViews(nodes: node.views(\(index)), tokens: tokens) }"
    case .value:
        guard let type = parameter.valueType else { return nil }
        accessor = "node.int(\(index)).map { \(valueFunction(type))($0, tokens) }"
    case .unsupportedConcrete, .unsupportedGeneric, .unsupportedBuilder: return nil
    }
    if parameter.isOptional { return accessor }
    let fallback = parameter.valueType.map { "\(valueFunction($0))(0, tokens)" } ?? zeroValue(parameter.kind)
    return "(\(accessor) ?? \(parameter.defaultText ?? fallback))"
}

private func valueFunction(_ type: String) -> String {
    "value_\(type.replacingOccurrences(of: ".", with: "_"))"
}

private func unescaped(_ name: String) -> String {
    name.replacingOccurrences(of: "`", with: "")
}

private func valueExpression(_ type: String, result: String, name: String) -> String {
    switch result {
    case "Font": "tokens.font(\"\(unescaped(name))\") ?? Font.\(name)"
    case "Color": "tokens.color(\"\(unescaped(name))\") ?? Color.\(name)"
    default: "\(result).\(name)"
    }
}

private func valueSwitch(_ type: String, names: [String]) -> String {
    let result = type == shapeStyleColorType ? "Color" : type
    var output = "@MainActor\nfunc \(valueFunction(type))(_ id: Int, _ tokens: RenderContext) -> \(result) {\n    switch id {\n"
    for (index, name) in names.enumerated().dropFirst() {
        output += "    case \(index): return \(valueExpression(type, result: result, name: name))\n"
    }
    let first = names.first.map { valueExpression(type, result: result, name: $0) } ?? "\(result).init()"
    output += "    default: return \(first)\n    }\n}\n\n"
    return output
}

private func zeroValue(_ kind: ParameterKind) -> String {
    switch kind {
    case .string: "\"\""
    case .localizedKey: "LocalizedStringKey(\"\")"
    case .bool: "false"
    case .boolBinding: "Binding.constant(false)"
    case .stringBinding: "Binding.constant(\"\")"
    default: "0"
    }
}

private func call(_ entry: APIEntry, firstIndex: Int) -> String {
    let arguments = entry.parameters.enumerated().compactMap { offset, parameter -> String? in
        let laterUnlabeled = entry.parameters[(offset + 1)...].contains { $0.isSupported && $0.label == nil }
        let keptDefault = laterUnlabeled ? parameter.defaultText : nil
        guard let value = argumentExpression(parameter, index: offset + firstIndex) ?? keptDefault else { return nil }
        return parameter.label.map { "\($0): \(value)" } ?? value
    }
    return "(\(arguments.joined(separator: ", ")))"
}

private func expression(_ entry: APIEntry) -> String {
    if entry.isInitializer {
        return "\(entry.owner)\(call(entry, firstIndex: 0))"
    }
    let base = entry.owner == "Text" ? "renderText(node.view(0), tokens)" : "renderView(node.view(0), tokens)"
    return "\(base).\(entry.name)\(call(entry, firstIndex: 1))"
}

public func writeBridge(_ entries: [APIEntry], values: [String: [String]] = [:]) -> String {
    let callable = entries.enumerated().filter { $0.element.isCallable }
    var output = "import EngineVM\nimport Foundation\nimport SwiftUI\n\n"
    for type in values.keys.sorted() {
        output += valueSwitch(type, names: values[type] ?? [])
    }
    output += "@MainActor\nfunc renderText(_ node: ViewNode, _ tokens: RenderContext) -> Text {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .text {
        output += "    case \(index): return text\(index)(node, tokens)\n"
    }
    output += "    default: return Text(verbatim: \"\")\n    }\n}\n\n"
    output += "@MainActor\nfunc renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .view {
        let isControl = entry.parameters.contains { [.action, .boolBinding, .stringBinding].contains($0.kind) }
        let call = "view\(index)(node, tokens)"
        output += "    case \(index): return \(isControl ? "tokens.control(\(call), node)" : call)\n"
    }
    output += "    default: return AnyView(SpecialView(node: node, tokens: tokens))\n    }\n}\n"
    for (index, entry) in callable {
        let isText = entry.result == .text
        let name = isText ? "text\(index)" : "view\(index)"
        let body = isText ? expression(entry) : "AnyView(\(expression(entry)))"
        output += "\n@MainActor @inline(never)\nprivate func \(name)(_ node: ViewNode, _ tokens: RenderContext) -> \(isText ? "Text" : "AnyView") {\n    \(body)\n}\n"
    }
    return output
}
