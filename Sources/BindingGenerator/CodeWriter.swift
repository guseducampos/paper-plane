private func literal(_ optional: String?) -> String {
    optional.map { "\"\($0)\"" } ?? "nil"
}

private func kindCase(_ kind: ParameterKind) -> String {
    ".\(kind.rawValue)"
}

public func writeAPITable(
    _ entries: [APIEntry],
    concreteMethods: [String: [String]],
    viewMemberNames: [String] = []
) -> String {
    let members = viewMemberNames.map { "\"\($0)\"" }.joined(separator: ", ")
    var output = "let swiftUIViewMemberNames: Set<String> = [\(members)]\n\n"
    output += "let swiftUIConcreteMethods: [String: Set<String>] = [\n"
    for type in concreteMethods.keys.sorted() {
        let names = (concreteMethods[type] ?? []).map { "\"\($0)\"" }.joined(separator: ", ")
        output += "    \"\(type)\": [\(names)],\n"
    }
    output += "]\n\nlet swiftUIEntries: [ViewAPI] = [\n"
    for (index, entry) in entries.enumerated() {
        let parameters = entry.parameters.map { parameter in
            let hasDefault = parameter.defaultText != nil
            return "ViewAPIParameter(label: \(literal(parameter.label)), kind: \(kindCase(parameter.kind)), hasDefault: \(hasDefault))"
        }
        output += "    ViewAPI(id: \(index), owner: \"\(entry.owner)\", name: \"\(entry.name)\", "
        output += "isCallable: \(entry.isCallable), isText: \(entry.result == .text), parameters: [\(parameters.joined(separator: ", "))]),\n"
    }
    output += "]\n"
    return output
}

private func argumentExpression(_ parameter: APIParameter, index: Int) -> String? {
    guard parameter.isSupported else { return nil }
    let accessor: String
    switch parameter.kind {
    case .string, .localizedKey: accessor = "node.string(\(index))"
    case .double: accessor = "node.double(\(index))"
    case .cgFloat: accessor = "node.cgFloat(\(index))"
    case .int: accessor = "node.int(\(index))"
    case .bool: accessor = "node.bool(\(index))"
    case .viewBuilder: return "{ ChildViews(nodes: node.views(\(index))) }"
    case .unsupportedConcrete, .unsupportedGeneric, .unsupportedBuilder: return nil
    }
    let value = parameter.kind == .localizedKey ? "\(accessor).map { LocalizedStringKey($0) }" : accessor
    if parameter.isOptional { return value }
    return "(\(value) ?? \(parameter.defaultText ?? zeroValue(parameter.kind)))"
}

private func zeroValue(_ kind: ParameterKind) -> String {
    switch kind {
    case .string: "\"\""
    case .localizedKey: "LocalizedStringKey(\"\")"
    case .bool: "false"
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
    let base = entry.owner == "Text" ? "renderText(node.view(0))" : "renderView(node.view(0))"
    return "\(base).\(entry.name)\(call(entry, firstIndex: 1))"
}

public func writeBridge(_ entries: [APIEntry]) -> String {
    let callable = entries.enumerated().filter { $0.element.isCallable }
    var output = "import EngineVM\nimport Foundation\nimport SwiftUI\n\n"
    output += "@MainActor\nfunc renderText(_ node: ViewNode) -> Text {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .text {
        output += "    case \(index): return \(expression(entry))\n"
    }
    output += "    default: return Text(verbatim: \"\")\n    }\n}\n\n"
    output += "@MainActor\nfunc renderView(_ node: ViewNode) -> AnyView {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .view {
        output += "    case \(index): return AnyView(\(expression(entry)))\n"
    }
    output += "    default: return AnyView(renderText(node))\n    }\n}\n"
    return output
}
