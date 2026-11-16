private func literal(_ optional: String?) -> String {
    optional.map { "\"\($0)\"" } ?? "nil"
}

private func kindCase(_ kind: ParameterKind) -> String {
    ".\(kind.rawValue)"
}

private func versionLiteral(_ version: APIVersion) -> String {
    "SystemVersion(\(version.major), \(version.minor))"
}

private func availabilityCondition(_ version: APIVersion) -> String {
    "macOS \(version.major).\(version.minor), iOS \(version.major).\(version.minor), *"
}

private func availabilityAttribute(_ version: APIVersion?) -> String {
    version.map { "@available(\(availabilityCondition($0)))\n" } ?? ""
}

private func isNewer(_ inner: APIVersion?, than outer: APIVersion?) -> Bool {
    guard let inner else { return false }
    return outer.map { inner > $0 } ?? true
}

private func returning(_ value: String, since version: APIVersion?, within outer: APIVersion? = nil, otherwise fallback: String) -> String {
    guard let version, isNewer(version, than: outer) else { return "return \(value)" }
    return "if #available(\(availabilityCondition(version))) { return \(value) } else { return \(fallback) }"
}

public func writeAPITable(
    _ entries: [APIEntry],
    concreteMethods: [String: [String]],
    viewMemberNames: [String] = [],
    chartsViewMemberNames: [String] = [],
    values: [String: [String]] = [:],
    shapeStyleTypes: [String: String] = [:],
    shapeTypes: [String: Bool] = [:],
    valueAvailability: [String: [String: APIVersion]] = [:],
    shapeStyleConformers: Set<String> = [],
    firstClassValueTypes: Set<String> = [],
    optionSetTypes: Set<String> = []
) -> String {
    let members = viewMemberNames.map { "\"\($0)\"" }.joined(separator: ", ")
    let chartsMembers = chartsViewMemberNames.map { "\"\($0)\"" }.joined(separator: ", ")
    var output = "let swiftUIViewMemberNames: Set<String> = [\(members)]\n\n"
    output += "let excludedModifierPrefixes: [String] = [\(excludedModifierPrefixes.map { "\"\($0)\"" }.joined(separator: ", "))]\n\n"
    output += "let chartsViewMemberNames: Set<String> = [\(chartsMembers)]\n\n"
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
    output += "]\n\nlet swiftUIShapeStyleTypes: [String: String] = [\n"
    for name in shapeStyleTypes.keys.sorted() {
        output += "    \"\(unescaped(name))\": \"\(shapeStyleTypes[name] ?? "")\",\n"
    }
    output += "]\n\nlet swiftUIShapeTypes: [String: Bool] = [\n"
    for name in shapeTypes.keys.sorted() {
        output += "    \"\(name)\": \(shapeTypes[name] ?? false),\n"
    }
    let callableEntries = Array(entries.enumerated()).filter { $0.element.isCallable }
    let styleTypes = Set(styleEntries(callableEntries, shapeStyleConformers: shapeStyleConformers).compactMap { styleOwner($0.element, shapeStyleConformers: shapeStyleConformers) })
    output += "]\n\nlet swiftUIStyleTypes: Set<String> = [\(styleTypes.sorted().map { "\"\($0)\"" }.joined(separator: ", "))]\n"
    output += "\nlet swiftUIFirstClassValueTypes: Set<String> = [\(firstClassValueTypes.sorted().map { "\"\($0)\"" }.joined(separator: ", "))]\n"
    output += "\nlet swiftUIOptionSetTypes: Set<String> = [\(optionSetTypes.sorted().map { "\"\($0)\"" }.joined(separator: ", "))]\n"
    let ordered = orderedNumberParameters.keys.sorted().compactMap { key -> String? in
        guard let labels = orderedNumberParameters[key], labels.count == 2 else { return nil }
        let lowerDefault = entries.first { "\($0.owner).\($0.name)" == key }?.parameters.first { $0.label == labels[0] }?.defaultText.flatMap(Double.init)
        return "\"\(key)\": OrderedNumberParameters(lower: \"\(labels[0])\", upper: \"\(labels[1])\", lowerDefault: \(lowerDefault.map { "\($0)" } ?? "nil"))"
    }
    output += "\nlet swiftUIOrderedNumberParameters: [String: OrderedNumberParameters] = [\(ordered.isEmpty ? ":" : ordered.joined(separator: ", "))]\n"
    let excluded = excludedValueMembers.keys.sorted().map { "\"\($0)\": \"\(excludedValueMembers[$0] ?? "")\"" }
    output += "\nlet swiftUIExcludedValueMembers: [String: String] = [\(excluded.isEmpty ? ":" : excluded.joined(separator: ", "))]\n"
    output += "\nlet swiftUIValueAvailability: [String: [String: SystemVersion]] = [\n"
    for type in values.keys.sorted() {
        let versions = (valueAvailability[type] ?? [:]).filter { values[type]?.contains($0.key) == true }
        guard !versions.isEmpty else { continue }
        let pairs = versions.keys.sorted().map { "\"\(unescaped($0))\": \(versionLiteral(versions[$0] ?? minimumAPIVersion))" }
        output += "    \"\(type)\": [\(pairs.joined(separator: ", "))],\n"
    }
    output += "]\n"
    var entryLines: [String] = []
    for (index, entry) in entries.enumerated() {
        var output = ""
        let parameters = entry.parameters.map { parameter in
            let hasDefault = parameter.defaultText != nil
            return "ViewAPIParameter(label: \(literal(parameter.label)), kind: \(kindCase(parameter.kind)), hasDefault: \(hasDefault), valueType: \(literal(parameter.valueType)), group: \(literal(parameter.group)))"
        }
        output += "ViewAPI(id: \(index), owner: \"\(entry.owner)\", name: \"\(entry.name)\", module: \"\(entry.module)\", "
        output += "isCallable: \(entry.isCallable), isText: \(entry.result == .text), isChartContent: \(entry.result == .chartContent), "
        output += "isDisfavored: \(entry.isDisfavored), parameters: [\(parameters.joined(separator: ", "))]"
        if let valueType = entry.valueType {
            output += ", valueType: \"\(valueType)\", hasReceiver: \(entry.hasReceiver), isValueOnly: \(entry.result == .value)"
        }
        if entry.isStaticMember {
            output += ", isStaticMember: true, isProperty: \(entry.isProperty)"
        }
        if let introduced = entry.introduced {
            output += ", introduced: \(versionLiteral(introduced))"
        }
        if entry.result == .image {
            output += ", isImage: true"
        }
        output += ")"
        entryLines.append(output)
    }
    return output + entriesTable(entryLines)
}

private let entriesPerFunction = 40

private func entriesTable(_ lines: [String]) -> String {
    let chunks = stride(from: 0, to: lines.count, by: entriesPerFunction).map { Array(lines[$0..<min($0 + entriesPerFunction, lines.count)]) }
    var output = "\nlet swiftUIEntries: [ViewAPI] = {\n    var entries: [ViewAPI] = []\n    entries.reserveCapacity(\(lines.count))\n"
    for index in chunks.indices {
        output += "    appendEntries\(index)(&entries)\n"
    }
    output += "    return entries\n}()\n"
    for (index, chunk) in chunks.enumerated() {
        output += "\nprivate func appendEntries\(index)(_ entries: inout [ViewAPI]) {\n"
        for line in chunk {
            output += "    entries.append(\(line))\n"
        }
        output += "}\n"
    }
    return output
}


private let plottableTypes = ["String", "Int", "Double"]

private func argumentExpression(
    _ parameter: APIParameter,
    index: Int,
    plottables: [String: String] = [:],
    style: String? = nil,
    isUnattended: Bool = false,
    isUnaryContent: Bool = false
) -> String? {
    guard parameter.isSupported else { return nil }
    let accessor: String
    switch parameter.kind {
    case .styleValue: return style.map { ".\($0)" }
    case .chartBuilder: return "{ ChartChildren(nodes: node.views(\(index)), tokens: tokens) }"
    case .plottable:
        guard let group = parameter.group, let type = plottables[group] else { return nil }
        return "node.plottable(\(index), as: \(type).self)"
    case .shape: return "shapeArgument(node.view(\(index)), tokens)"
    case .insettableShape: return "concreteShape"
    case .string: accessor = "node.string(\(index))"
    case .localizedKey: accessor = "node.key(\(index), tokens)"
    case .localizedResource: accessor = "node.resource(\(index))"
    case .action: return "{ tokens.\(isUnattended ? "performUnattended" : "perform")(node.action(\(index))) }"
    case .double: accessor = "node.double(\(index))"
    case .cgFloat: accessor = "node.cgFloat(\(index))"
    case .int: accessor = "node.int(\(index))"
    case .bool: accessor = "node.bool(\(index))"
    case .boolBinding: accessor = "tokens.boolBinding(node, \(index))"
    case .stringBinding: accessor = "tokens.stringBinding(node, \(index))"
    case .intBinding: accessor = "tokens.intBinding(node, \(index))"
    case .doubleBinding: accessor = "tokens.doubleBinding(node, \(index))"
    case .intRange: accessor = "node.intRange(\(index))"
    case .doubleRange: accessor = "node.doubleRange(\(index))"
    case .axis: accessor = "node.axis(\(index))"
    case .viewBuilder where isUnaryContent: return "{ NodeView(node: node.views(\(index))[0], tokens: tokens) }"
    case .viewBuilder: return "{ ChildViews(nodes: node.views(\(index)), tokens: tokens) }"
    case .viewValue: return "renderView(node.view(\(index)), tokens)"
    case .valueArray:
        guard let type = parameter.valueType else { return nil }
        accessor = "node.values(\(index), tokens, \(valueArgumentFunction(type)))"
    case .value:
        guard let type = parameter.valueType else { return nil }
        accessor = "\(valueArgumentFunction(type))(node.argumentValue(\(index)), tokens)"
    case .unsupportedConcrete, .unsupportedGeneric, .unsupportedBuilder, .unsupportedRange: return nil
    }
    if parameter.isOptional { return accessor }
    let valueFallback = parameter.kind == .valueArray ? nil : parameter.valueType.map { computedOnlyFallbacks[$0] ?? "\(valueFunction($0))(0, tokens)" }
    let fallback = valueFallback ?? zeroValue(parameter.kind)
    let isStyle = parameter.valueType == shapeStyleType || parameter.valueType == colorStyleType
    let defaultValue = parameter.defaultText.map { isStyle && $0.hasPrefix(".") ? "AnyShapeStyle(\($0))" : $0 }
    return "(\(accessor) ?? \(defaultValue ?? fallback))"
}

private func valueFunction(_ type: String) -> String {
    "value_\(type.replacingOccurrences(of: ".", with: "_"))"
}

private func valueArgumentFunction(_ type: String) -> String {
    "valueArgument_\(type.replacingOccurrences(of: ".", with: "_"))"
}

private func valueNodeFunction(_ type: String) -> String {
    "valueNode_\(type.replacingOccurrences(of: ".", with: "_"))"
}

private func valueResultType(_ type: String) -> String {
    switch type {
    case shapeStyleType, colorStyleType: "AnyShapeStyle"
    case shapeStyleColorType: "Color"
    default: type
    }
}

private func valueArgumentSwitch(
    _ type: String,
    hasStatics: Bool,
    computedType: String?,
    since introduced: APIVersion?,
    takesStyles: Bool = false,
    isOptionSet: Bool = false
) -> String {
    var output = "\(availabilityAttribute(introduced))@MainActor\nfunc \(valueArgumentFunction(type))(_ argument: ViewArgument?, _ tokens: RenderContext) -> \(valueResultType(type))? {\n    switch argument {\n"
    if hasStatics {
        output += "    case .int(let id)?: return \(valueFunction(type))(id, tokens)\n"
    }
    if let computedType {
        let wrap = valueResultType(type) == "AnyShapeStyle" ? ".map(AnyShapeStyle.init)" : ""
        let styles = takesStyles ? " ?? styleNode(node, tokens)" : ""
        output += "    case .view(let node)?: return \(valueNodeFunction(computedType))(node, tokens)\(wrap)\(styles)\n"
    } else if hasStatics {
        if isOptionSet {
            output += "    case .view(let node)? where node.api == optionSetAPI:\n"
            output += "        return \(type)(node.views(0).compactMap { \(valueArgumentFunction(type))(.view($0), tokens) })\n"
        }
        output += "    case .view(let node)?: return node.staticValue.map { \(valueFunction(type))($0, tokens) }\n"
    }
    output += "    default: return nil\n    }\n}\n\n"
    return output
}

private func valueCall(_ entry: APIEntry) -> String {
    if entry.isInitializer {
        return "\(entry.owner)\(call(entry, firstIndex: 0))"
    }
    if entry.hasReceiver {
        return "\(valueArgumentFunction(entry.owner))(node.argumentValue(0), tokens)?.\(entry.name)\(call(entry, firstIndex: 1))"
    }
    return "\(entry.owner).\(entry.name)\(call(entry, firstIndex: 0))"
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

private func valueSwitch(
    _ type: String,
    names: [String],
    shapeStyleTypes: [String: String],
    since introduced: APIVersion?,
    nameVersions: [String: APIVersion]
) -> String {
    let isShapeStyle = type == shapeStyleType || type == colorStyleType
    let result = isShapeStyle ? "AnyShapeStyle" : type == shapeStyleColorType ? "Color" : type
    func expression(_ name: String) -> String {
        guard isShapeStyle else { return valueExpression(type, result: result, name: name) }
        let qualifiedColor = name.hasPrefix(colorQualifier) ? String(name.dropFirst(colorQualifier.count)) : nil
        let concrete = qualifiedColor == nil ? shapeStyleTypes[name] ?? "Color" : "Color"
        return "AnyShapeStyle(\(valueExpression(type, result: concrete, name: qualifiedColor ?? name)))"
    }
    var output = "\(availabilityAttribute(introduced))@MainActor\nfunc \(valueFunction(type))(_ id: Int, _ tokens: RenderContext) -> \(result) {\n    switch id {\n"
    let fallback = names.first { !isNewer(nameVersions[$0], than: introduced) }.map(expression) ?? "\(result).init()"
    for (index, name) in names.enumerated().dropFirst() {
        output += "    case \(index): \(returning(expression(name), since: nameVersions[name], within: introduced, otherwise: fallback))\n"
    }
    let first = names.first.map { returning(expression($0), since: nameVersions[$0], within: introduced, otherwise: fallback) } ?? "return \(fallback)"
    output += "    default: \(first)\n    }\n}\n\n"
    return output
}

private let colorQualifier = "Color."
private let computedOnlyFallbacks = ["Gradient": "Gradient(colors: [])", "GridItem": "GridItem()", "GridItem.Size": ".flexible()"]
private let emptyImage = "Image(size: CGSize(width: 0, height: 0)) { _ in }"

private func zeroValue(_ kind: ParameterKind) -> String {
    switch kind {
    case .string: "\"\""
    case .localizedKey: "LocalizedStringKey(\"\")"
    case .localizedResource: "LocalizedStringResource(stringLiteral: \"\")"
    case .bool: "false"
    case .boolBinding: "Binding.constant(false)"
    case .stringBinding: "Binding.constant(\"\")"
    case .intBinding: "Binding.constant(0)"
    case .doubleBinding: "Binding.constant(0.0)"
    case .valueArray: "[]"
    case .intRange: "0...1"
    case .doubleRange: "0.0...1.0"
    case .axis: "(x: 0, y: 0, z: 1)"
    default: "0"
    }
}

private func call(_ entry: APIEntry, firstIndex: Int, plottables: [String: String] = [:], style: String? = nil, isUnaryContent: Bool = false) -> String {
    let arguments = entry.parameters.enumerated().compactMap { offset, parameter -> String? in
        let laterUnlabeled = entry.parameters[(offset + 1)...].contains { $0.isSupported && $0.label == nil }
        let keptDefault = laterUnlabeled ? parameter.defaultText : nil
        let written = argumentExpression(
            parameter,
            index: offset + firstIndex,
            plottables: plottables,
            style: style,
            isUnattended: entry.runsItsActionWithoutAUser,
            isUnaryContent: isUnaryContent
        )
        guard let value = written ?? keptDefault else { return nil }
        return parameter.label.map { "\($0): \(value)" } ?? value
    }
    return "(\(arguments.joined(separator: ", ")))"
}

private func receiver(_ entry: APIEntry) -> String {
    switch entry.result {
    case .text: "renderText(node.view(0), tokens)"
    case .image: "renderImage(node.view(0), tokens)"
    case .view: "renderView(node.view(0), tokens)"
    case .chartContent: "renderChartContent(node.view(0), tokens)"
    case .value: "node"
    }
}

private func constructor(_ entry: APIEntry) -> String {
    if entry.isProperty { return "\(entry.owner).\(entry.name)" }
    if entry.isStaticMember { return "\(entry.owner).\(entry.name)\(call(entry, firstIndex: 0))" }
    return "\(entry.owner)\(call(entry, firstIndex: 0))"
}

private func insettableShapeSwitch(_ entry: APIEntry, index: Int, shapes: [(offset: Int, element: APIEntry)], body: String) -> String {
    var output = "let shape = node.view(\(index))\n    switch shape.api {\n"
    for (shapeIndex, shape) in shapes {
        if let version = shape.introduced, isNewer(version, than: entry.introduced) {
            output += "    case \(shapeIndex):\n        guard #available(\(availabilityCondition(version))) else { return AnyView(EmptyView()) }\n"
            output += "        let concreteShape = shape\(shapeIndex)(shape, tokens)\n        return \(body)\n"
            continue
        }
        output += "    case \(shapeIndex):\n        let concreteShape = shape\(shapeIndex)(shape, tokens)\n        return \(body)\n"
    }
    output += "    default: return AnyView(EmptyView())\n    }"
    return output
}

private func expression(_ entry: APIEntry, plottables: [String: String] = [:], style: String? = nil, isUnaryContent: Bool = false) -> String {
    if entry.isStaticMember {
        return constructor(entry)
    }
    if entry.isInitializer {
        return "\(entry.owner)\(call(entry, firstIndex: 0, plottables: plottables, style: style, isUnaryContent: isUnaryContent))"
    }
    return "\(receiver(entry)).\(entry.name)\(call(entry, firstIndex: 1, plottables: plottables, style: style))"
}

private func plottableGroups(_ entry: APIEntry) -> [(group: String, index: Int)] {
    var seen = Set<String>()
    let firstIndex = entry.isInitializer ? 0 : 1
    return entry.parameters.enumerated().compactMap { offset, parameter in
        guard parameter.kind == .plottable, let group = parameter.group, seen.insert(group).inserted else { return nil }
        return (group, offset + firstIndex)
    }
}

private func combinations(_ count: Int) -> [[String]] {
    guard count > 0 else { return [[]] }
    return combinations(count - 1).flatMap { prefix in plottableTypes.map { prefix + [$0] } }
}

private let unaryContentContainers: Set<String> = ["ScrollView"]

private func unaryContentBody(_ entry: APIEntry) -> String {
    let builders = entry.parameters.indices.filter { entry.parameters[$0].kind == .viewBuilder }
    guard builders.count == 1, let content = builders.first else { return "AnyView(\(expression(entry)))" }
    let single = "AnyView(\(expression(entry, isUnaryContent: true)))"
    return "guard node.views(\(content)).count == 1 else { return AnyView(\(expression(entry))) }\n    return \(single)"
}

private func chartContentBody(_ entry: APIEntry) -> String {
    let groups = plottableGroups(entry)
    guard !groups.isEmpty else { return "AnyChartContent(\(expression(entry)))" }
    let subject = groups.map { "node.plottableKind(\($0.index))" }
    var output = "switch (\(subject.joined(separator: ", "))) {\n"
    let all = combinations(groups.count)
    for (offset, types) in all.enumerated() {
        let plottables = Dictionary(uniqueKeysWithValues: zip(groups.map(\.group), types))
        let pattern = types.map { ".\($0.lowercased())" }.joined(separator: ", ")
        let label = offset == all.count - 1 ? "default" : "case (\(pattern))"
        output += "    \(label): return AnyChartContent(\(expression(entry, plottables: plottables)))\n"
    }
    return output + "    }"
}

private func styleSwitch(_ entry: APIEntry, styleValues: [String: [String]], valueAvailability: [String: [String: APIVersion]]) -> String {
    let firstIndex = entry.isInitializer ? 0 : 1
    guard let position = entry.parameters.firstIndex(where: { $0.kind == .styleValue }),
          let names = entry.parameters[position].valueType.flatMap({ styleValues[$0] }) else {
        return "AnyView(EmptyView())"
    }
    let versions = entry.parameters[position].valueType.flatMap { valueAvailability[$0] } ?? [:]
    func styled(_ name: String) -> String { "AnyView(\(expression(entry, style: name)))" }
    let fallback = names.first { !isNewer(versions[$0], than: entry.introduced) }.map(styled) ?? "AnyView(EmptyView())"
    var output = "switch node.int(\(position + firstIndex)) ?? 0 {\n"
    for (index, name) in names.enumerated().dropFirst() {
        output += "    case \(index): \(returning(styled(name), since: versions[name], within: entry.introduced, otherwise: fallback))\n"
    }
    let first = names.first.map { returning(styled($0), since: versions[$0], within: entry.introduced, otherwise: fallback) } ?? "return \(fallback)"
    output += "    default: \(first)\n    }"
    return output
}

private func styleOwner(_ entry: APIEntry, shapeStyleConformers: Set<String>) -> String? {
    let owner = entry.result == .value ? entry.valueType : entry.isInitializer && entry.result == .view ? entry.owner : nil
    guard let owner, owner != "Color", shapeStyleConformers.contains(owner) else { return nil }
    return owner
}

func styleEntries(_ callable: [(offset: Int, element: APIEntry)], shapeStyleConformers: Set<String>) -> [(offset: Int, element: APIEntry)] {
    callable.filter { styleOwner($0.element, shapeStyleConformers: shapeStyleConformers) != nil }
}

private func styleNodeFunction(_ callable: [(offset: Int, element: APIEntry)], shapeStyleConformers: Set<String>) -> String {
    let styles = styleEntries(callable, shapeStyleConformers: shapeStyleConformers)
    var output = "@MainActor\nfunc styleNode(_ node: ViewNode, _ tokens: RenderContext) -> AnyShapeStyle? {\n    switch node.api {\n"
    for (index, entry) in styles {
        let built = entry.result == .value ? "value\(index)(node, tokens).map(AnyShapeStyle.init)" : "AnyShapeStyle(style\(index)(node, tokens))"
        output += "    case \(index): \(returning(built, since: entry.introduced, otherwise: "nil"))\n"
    }
    output += "    default: return specialStyle(node, tokens)\n    }\n}\n"
    for (index, entry) in styles where entry.result == .view {
        output += "\n\(availabilityAttribute(entry.introduced))@MainActor @inline(never)\nprivate func style\(index)(_ node: ViewNode, _ tokens: RenderContext) -> \(entry.owner) {\n    \(constructor(entry))\n}\n"
    }
    return output + "\n"
}

let viewsListingTheirContentAsElements: Set<String> = ["Group", "Section"]

public func writeBridge(
    _ entries: [APIEntry],
    styleValues: [String: [String]] = [:],
    values: [String: [String]] = [:],
    shapeStyleTypes: [String: String] = [:],
    shapeTypes: [String: Bool] = [:],
    valueAvailability: [String: [String: APIVersion]] = [:],
    typeAvailability: [String: APIVersion] = [:],
    shapeStyleConformers: Set<String> = [],
    optionSetTypes: Set<String> = []
) -> String {
    let callable = entries.enumerated().filter { $0.element.isCallable }
    let shapeInits = callable.filter { ($0.element.isInitializer || $0.element.isStaticMember) && shapeTypes[$0.element.owner] != nil }
    let insettableInits = shapeInits.filter { shapeTypes[$0.element.owner] == true }
    var output = "import Charts\nimport EngineVM\nimport Foundation\nimport SwiftUI\n\n"
    let lifecycle = callable.filter { $0.element.runsItsActionWithoutAUser }.map { String($0.offset) }
    output += "let apisRunningTheirActionWithoutAUser: Set<Int> = [\(lifecycle.joined(separator: ", "))]\n\n"
    let elementContainers = callable.filter { $0.element.isInitializer && viewsListingTheirContentAsElements.contains($0.element.owner) }.map { String($0.offset) }
    output += "let apisListingTheirContentAsElements: Set<Int> = [\(elementContainers.joined(separator: ", "))]\n\n"
    for type in values.keys.sorted() {
        output += valueSwitch(
            type,
            names: values[type] ?? [],
            shapeStyleTypes: shapeStyleTypes,
            since: typeAvailability[type],
            nameVersions: valueAvailability[type] ?? [:]
        )
    }
    let computed = Dictionary(grouping: callable.filter { $0.element.valueType != nil }) { $0.element.valueType ?? "" }
    for type in Set(values.keys).union(computed.keys).sorted() {
        let isStyle = [shapeStyleType, colorStyleType, shapeStyleColorType].contains(type)
        let computedType = isStyle ? (computed["Color"] == nil ? nil : "Color") : (computed[type] == nil ? nil : type)
        output += valueArgumentSwitch(
            type,
            hasStatics: values[type] != nil,
            computedType: computedType,
            since: typeAvailability[type],
            takesStyles: type == shapeStyleType,
            isOptionSet: optionSetTypes.contains(type)
        )
    }
    for type in computed.keys.sorted() {
        output += "\(availabilityAttribute(typeAvailability[type]))@MainActor\nfunc \(valueNodeFunction(type))(_ node: ViewNode, _ tokens: RenderContext) -> \(type)? {\n"
        if values[type] != nil {
            output += "    if let id = node.staticValue { return \(valueFunction(type))(id, tokens) }\n"
        }
        output += "    switch node.api {\n"
        for (index, entry) in computed[type] ?? [] {
            output += "    case \(index): \(returning("value\(index)(node, tokens)", since: entry.introduced, within: typeAvailability[type], otherwise: "nil"))\n"
        }
        output += "    default: return nil\n    }\n}\n\n"
    }
    output += styleNodeFunction(callable, shapeStyleConformers: shapeStyleConformers)
    output += "@MainActor\nfunc renderText(_ node: ViewNode, _ tokens: RenderContext) -> Text {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .text {
        output += "    case \(index): \(returning("text\(index)(node, tokens)", since: entry.introduced, otherwise: "Text(verbatim: \"\")"))\n"
    }
    output += "    default: return Text(verbatim: \"\")\n    }\n}\n\n"
    output += "@MainActor\nfunc renderImage(_ node: ViewNode, _ tokens: RenderContext) -> Image {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .image {
        output += "    case \(index): \(returning("image\(index)(node, tokens)", since: entry.introduced, otherwise: emptyImage))\n"
    }
    output += "    default: return \(emptyImage)\n    }\n}\n\n"
    output += "@MainActor\nfunc renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .image {
        output += "    case \(index): \(returning("AnyView(image\(index)(node, tokens))", since: entry.introduced, otherwise: "AnyView(EmptyView())"))\n"
    }
    for (index, entry) in callable where entry.result == .view {
        let isControl = entry.parameters.contains { $0.kind.isControl } && !entry.runsItsActionWithoutAUser
        let isChart = entry.isInitializer && entry.parameters.contains { $0.kind == .chartBuilder }
        let call = "view\(index)(node, tokens)"
        let dispatched = isControl ? "tokens.control(\(call), node)" : isChart ? "tokens.chart(\(call))" : call
        output += "    case \(index): \(returning(dispatched, since: entry.introduced, otherwise: "AnyView(EmptyView())"))\n"
    }
    output += "    default: return specialView(node, tokens)\n    }\n}\n\n"
    output += "@MainActor\nfunc renderChartContent(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .chartContent {
        output += "    case \(index): \(returning("chart\(index)(node, tokens)", since: entry.introduced, otherwise: "specialChartContent(node, tokens)"))\n"
    }
    output += "    default: return specialChartContent(node, tokens)\n    }\n}\n"
    output += "\n@MainActor\nfunc shapeArgument(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {\n    switch node.api {\n"
    for (index, entry) in shapeInits {
        output += "    case \(index): \(returning("AnyShape(shape\(index)(node, tokens))", since: entry.introduced, otherwise: "AnyShape(Rectangle())"))\n"
    }
    output += "    default: return AnyShape(Rectangle())\n    }\n}\n"
    for (index, entry) in shapeInits {
        output += "\n\(availabilityAttribute(entry.introduced))@MainActor @inline(never)\nprivate func shape\(index)(_ node: ViewNode, _ tokens: RenderContext) -> \(entry.owner) {\n    \(constructor(entry))\n}\n"
    }
    for (index, entry) in callable {
        let name: String
        let type: String
        let body: String
        switch entry.result {
        case .text: (name, type, body) = ("text\(index)", "Text", expression(entry))
        case .image: (name, type, body) = ("image\(index)", "Image", expression(entry))
        case .view where shapeProtocols.contains(entry.owner):
            let receivers = shapeInits.filter { entry.owner != "InsettableShape" || shapeTypes[$0.element.owner] == true }
            var cases = "let shape = node.view(0)\n    switch shape.api {\n"
            for (shapeIndex, shape) in receivers {
                let drawn = "AnyView(shape\(shapeIndex)(shape, tokens).\(entry.name)\(call(entry, firstIndex: 1)))"
                cases += "    case \(shapeIndex): \(returning(drawn, since: shape.introduced, within: entry.introduced, otherwise: "AnyView(EmptyView())"))\n"
            }
            cases += "    default: return AnyView(EmptyView())\n    }"
            (name, type, body) = ("view\(index)", "AnyView", cases)
        case .view where entry.parameters.contains(where: { $0.kind == .insettableShape }):
            let offset = entry.parameters.firstIndex { $0.kind == .insettableShape } ?? 0
            let shapeIndex = offset + (entry.isInitializer ? 0 : 1)
            (name, type, body) = ("view\(index)", "AnyView", insettableShapeSwitch(entry, index: shapeIndex, shapes: insettableInits, body: "AnyView(\(expression(entry)))"))
        case .view where entry.parameters.contains(where: { $0.kind == .styleValue }):
            (name, type, body) = ("view\(index)", "AnyView", styleSwitch(entry, styleValues: styleValues, valueAvailability: valueAvailability))
        case .view where unaryContentContainers.contains(entry.owner) && entry.isInitializer:
            (name, type, body) = ("view\(index)", "AnyView", unaryContentBody(entry))
        case .view: (name, type, body) = ("view\(index)", "AnyView", "AnyView(\(expression(entry)))")
        case .chartContent: (name, type, body) = ("chart\(index)", "AnyChartContent", chartContentBody(entry))
        case .value: (name, type, body) = ("value\(index)", "\(entry.valueType ?? entry.owner)?", valueCall(entry))
        }
        output += "\n\(availabilityAttribute(entry.introduced))@MainActor @inline(never)\nprivate func \(name)(_ node: ViewNode, _ tokens: RenderContext) -> \(type) {\n    \(body)\n}\n"
        if entry.result == .view, let valueType = entry.valueType {
            output += "\n\(availabilityAttribute(entry.introduced))@MainActor @inline(never)\nprivate func value\(index)(_ node: ViewNode, _ tokens: RenderContext) -> \(valueType)? {\n    \(valueCall(entry))\n}\n"
        }
    }
    return output
}
