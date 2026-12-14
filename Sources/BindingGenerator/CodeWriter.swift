private func literal(_ optional: String?) -> String {
    optional.map { "\"\($0)\"" } ?? "nil"
}

private func kindCase(_ kind: ParameterKind) -> String {
    ".\(kind.rawValue)"
}

private func versionLiteral(_ version: APIVersion) -> String {
    "SystemVersion(\(version.major), \(version.minor))"
}

private func platformVersionLiteral(_ version: PlatformVersion) -> String {
    switch version {
    case .unavailable: "nil"
    case .always: versionLiteral(minimumAPIVersion)
    case .since(let version): versionLiteral(version)
    }
}

private func availabilityLiteral(_ availability: Availability) -> String {
    "APIAvailability(macOS: \(platformVersionLiteral(availability.macOS)), iOS: \(platformVersionLiteral(availability.iOS)))"
}

private func versionChecks(_ availability: Availability, within outer: Availability = .everywhere) -> [String] {
    InterfacePlatform.allCases.compactMap { platform in
        guard outer[platform].isAvailable, let version = availability[platform].newerVersion,
              !availability[platform].isCovered(by: outer[platform]) else { return nil }
        return "\(platform.rawValue) \(version.major).\(version.minor)"
    }
}

private func availabilityCondition(_ checks: [String]) -> String {
    (checks + ["*"]).joined(separator: ", ")
}

private func availabilityAttribute(_ availability: Availability) -> String {
    let checks = versionChecks(availability)
    return checks.isEmpty ? "" : "@available(\(availabilityCondition(checks)))\n"
}

private func isPresent(_ inner: Availability, within outer: Availability) -> Bool {
    outer.availablePlatforms.allSatisfy { inner[$0].isAvailable }
}

private func isUsable(_ inner: Availability, within outer: Availability) -> Bool {
    inner.isCovered(by: outer)
}

private func platformGuard(_ code: String, _ inner: Availability, within outer: Availability = .everywhere) -> String {
    guard !isPresent(inner, within: outer) else { return code }
    let platforms = outer.availablePlatforms.filter { inner[$0].isAvailable }
    guard !platforms.isEmpty else { return "" }
    let condition = platforms.map { "os(\($0.rawValue))" }.joined(separator: " || ")
    return "#if \(condition)\n\(code)#endif\n"
}

private func returning(_ value: String, since availability: Availability, within outer: Availability = .everywhere, otherwise fallback: String) -> String {
    let checks = versionChecks(availability, within: outer)
    guard !checks.isEmpty else { return "return \(value)" }
    return "if #available(\(availabilityCondition(checks))) { return \(value) } else { return \(fallback) }"
}

private func caseLine(_ label: String, _ value: String, since availability: Availability, within outer: Availability = .everywhere, otherwise fallback: String) -> String {
    platformGuard("    case \(label): \(returning(value, since: availability, within: outer, otherwise: fallback))\n", availability, within: outer)
}

public func writeAPITable(
    _ entries: [APIEntry],
    concreteMethods: [String: [String]],
    viewMemberNames: [String] = [],
    chartsViewMemberNames: [String] = [],
    values: [String: [String]] = [:],
    shapeStyleTypes: [String: String] = [:],
    shapeTypes: [String: Bool] = [:],
    valueAvailability: [String: [String: Availability]] = [:],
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
    output += "\nlet swiftUIMaximumLineLimit = \(maximumLineLimit)\n"
    output += "\nlet swiftUIOrderedNumberParameters: [String: OrderedNumberParameters] = [\(ordered.isEmpty ? ":" : ordered.joined(separator: ", "))]\n"
    let excluded = excludedValueMembers.keys.sorted().map { "\"\($0)\": \"\(excludedValueMembers[$0] ?? "")\"" }
    output += "\nlet swiftUIExcludedValueMembers: [String: String] = [\(excluded.isEmpty ? ":" : excluded.joined(separator: ", "))]\n"
    output += "\nlet swiftUIValueAvailability: [String: [String: APIAvailability]] = [\n"
    for type in values.keys.sorted() {
        let versions = (valueAvailability[type] ?? [:]).filter { values[type]?.contains($0.key) == true }
        guard !versions.isEmpty else { continue }
        let pairs = versions.keys.sorted().map { "\"\(unescaped($0))\": \(availabilityLiteral(versions[$0] ?? .everywhere))" }
        output += "    \"\(type)\": [\(pairs.joined(separator: ", "))],\n"
    }
    output += "]\n"
    var entryLines: [String] = []
    for (index, entry) in entries.enumerated() {
        var output = ""
        let parameters = entry.parameters.map { parameter in
            let hasDefault = parameter.defaultText != nil
            return "ViewAPIParameter(label: \(literal(parameter.label)), kind: \(kindCase(parameter.kind)), hasDefault: \(hasDefault), valueType: \(literal(parameter.valueType)), group: \(literal(parameter.group))\(parameter.acceptsDates ? ", acceptsDates: true" : "")\(parameter.isResourceBundle ? ", isResourceBundle: true" : ""))"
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
        if entry.availability != .everywhere {
            output += ", availability: \(availabilityLiteral(entry.availability))"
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
private let datePlottableTypes = plottableTypes + ["Date"]

private func argumentExpression(
    _ parameter: APIParameter,
    index: Int,
    plottables: [String: String] = [:],
    style: String? = nil,
    isUnattended: Bool = false,
    isUnaryContent: Bool = false,
    isTypedContent: Bool = false,
    takesBundle: Bool = false
) -> String? {
    if parameter.isResourceBundle { return "resourceBundle(node.argumentValue(\(index)), tokens)" }
    guard parameter.isSupported else { return nil }
    let accessor: String
    switch parameter.kind {
    case .string where parameter.label == hostImageLabel && !takesBundle:
        return "programImageResource(\(argumentExpression(parameter, index: index, takesBundle: true) ?? "\"\""))"
    case .styleValue: return style.map { ".\($0)" }
    case .chartBuilder: return "{ ChartChildren(nodes: node.views(\(index)), tokens: tokens) }"
    case .plottable:
        guard let group = parameter.group, let type = plottables[group] else { return nil }
        return "node.plottable(\(index), as: \(type).self)"
    case .shape: return "shapeArgument(node.view(\(index)), tokens)"
    case .insettableShape: return "concreteShape"
    case .string: accessor = "node.string(\(index))"
    case .localizedKey where !takesBundle && parameter.isOptional: return "node.key(\(index), tokens).map(isolatedText)"
    case .localizedKey where !takesBundle: return isolatedTitleText(index)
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
    case .viewBuilder where isTypedContent: return "{ content }"
    case .viewBuilder where isUnaryContent: return "{ NodeView(node: node.views(\(index))[0], tokens: tokens) }"
    case .viewBuilder: return "{ SlotChildren(nodes: node.views(\(index)), tokens: tokens) }"
    case .viewValue: return "renderView(node.view(\(index)), tokens)"
    case .valueArray:
        guard let type = parameter.valueType else { return nil }
        accessor = "node.values(\(index), tokens, \(valueArgumentFunction(type)))" + (parameter.isSet ? ".map { Set($0) }" : "")
            + (type == gridItemType ? ".map(safeGridItems)" : "")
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
    since introduced: Availability,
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
    output += "    default: return nil\n    }\n}\n"
    return platformGuard(output, introduced) + "\n"
}

private func valueCall(_ entry: APIEntry) -> String {
    if let asset = packageAssetConstructor(entry) { return asset }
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
    since introduced: Availability,
    nameVersions: [String: Availability]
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
    let fallback = names.first { isUsable(nameVersions[$0] ?? .everywhere, within: introduced) }.map(expression) ?? "\(result).init()"
    output += switchBody(names.map { (expression($0), nameVersions[$0] ?? .everywhere) }, within: introduced, fallback: fallback)
    output += "}\n"
    return platformGuard(output, introduced) + "\n"
}

private func switchBody(_ choices: [(value: String, availability: Availability)], within outer: Availability, fallback: String) -> String {
    var output = ""
    for (index, choice) in choices.enumerated().dropFirst() {
        output += caseLine("\(index)", choice.value, since: choice.availability, within: outer, otherwise: fallback)
    }
    guard let first = choices.first else { return output + "    default: return \(fallback)\n    }\n" }
    guard isPresent(first.availability, within: outer) else {
        output += caseLine("0", first.value, since: first.availability, within: outer, otherwise: fallback)
        return output + "    default: return \(fallback)\n    }\n"
    }
    return output + "    default: \(returning(first.value, since: first.availability, within: outer, otherwise: fallback))\n    }\n"
}

private let colorQualifier = "Color."
private let computedOnlyFallbacks = ["Gradient": "Gradient(colors: [])", "GridItem": "GridItem()", "GridItem.Size": ".flexible()", "EdgeInsets": "EdgeInsets()"]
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

private let hostImageLabel = "image"
private let systemImageLabel = "systemImage"
private let titleContentModifiers: Set<String> = ["chartXAxisLabel", "chartYAxisLabel"]

private func isolatedTitleText(_ index: Int) -> String {
    "isolatedText(node.key(\(index), tokens) ?? LocalizedStringKey(\"\"))"
}

private struct IsolatedTitle {
    let titleOffset: Int
    let iconOffset: Int?
    let valueOffset: Int?
    let owner: String

    init?(_ entry: APIEntry) {
        let takesTitleFirst = entry.isInitializer || titleContentModifiers.contains(entry.name)
        guard takesTitleFirst, !entry.isStaticMember, entry.parameters.first?.kind == .localizedKey,
              !entry.parameters.contains(where: { $0.isResourceBundle }) else { return nil }
        titleOffset = 0
        iconOffset = entry.parameters.firstIndex { $0.kind == .string && ($0.label == systemImageLabel || $0.label == hostImageLabel) }
        valueOffset = entry.owner == "LabeledContent" ? entry.parameters.firstIndex { $0.kind == .string && $0.label == "value" } : nil
        owner = entry.isInitializer ? entry.owner : entry.name
    }

    func skips(_ offset: Int) -> Bool {
        offset == titleOffset || offset == iconOffset || offset == valueOffset
    }

    func leadingArguments(firstIndex: Int) -> [String] {
        owner == "MenuButton" ? ["label: \(isolatedTitleText(titleOffset + firstIndex))"] : []
    }

    func trailingArguments(_ entry: APIEntry, firstIndex: Int) -> [String] {
        let title = isolatedTitleText(titleOffset + firstIndex)
        let icon = iconOffset.map { icon(entry.parameters[$0], index: $0 + firstIndex) }
        switch owner {
        case "MenuButton":
            return []
        case "Label":
            return ["title: { \(title) }", "icon: { \(icon ?? "EmptyView()") }"]
        case "Section":
            return ["header: { \(title) }"]
        case _ where titleContentModifiers.contains(owner):
            return ["content: { \(title) }"]
        default:
            let content = valueOffset.map { ["content: { Text(verbatim: (node.string(\($0 + firstIndex)) ?? \"\")) }"] } ?? []
            return content + ["label: { \(icon.map { "Label(title: { \(title) }, icon: { \($0) })" } ?? title) }"]
        }
    }

    private func icon(_ parameter: APIParameter, index: Int) -> String {
        let name = "(node.string(\(index)) ?? \"\")"
        return parameter.label == systemImageLabel ? "Image(systemName: \(name))" : "Image(programImageResource(\(name)))"
    }
}

private func call(_ entry: APIEntry, firstIndex: Int, plottables: [String: String] = [:], style: String? = nil, isUnaryContent: Bool = false, isTypedContent: Bool = false) -> String {
    let takesBundle = entry.parameters.contains { $0.isResourceBundle }
    func written(_ offset: Int) -> String? {
        let parameter = entry.parameters[offset]
        let laterUnlabeled = entry.parameters[(offset + 1)...].contains { $0.isSupported && $0.label == nil }
        let keptDefault = laterUnlabeled ? parameter.defaultText : nil
        return argumentExpression(
            parameter,
            index: offset + firstIndex,
            plottables: plottables,
            style: style,
            isUnattended: entry.runsItsActionWithoutAUser,
            isUnaryContent: isUnaryContent,
            isTypedContent: isTypedContent,
            takesBundle: takesBundle
        ) ?? keptDefault
    }
    let steppedSlider = steppedSliderOffsets(entry)
    let isolatedTitle = IsolatedTitle(entry)
    var arguments = isolatedTitle?.leadingArguments(firstIndex: firstIndex) ?? []
    arguments += entry.parameters.enumerated().compactMap { offset, parameter -> String? in
        if isolatedTitle?.skips(offset) == true { return nil }
        guard let found = written(offset) else { return nil }
        var value = isCappedLineLimit(entry, parameter) ? "cappedLineLimit(\(found))" : found
        if let steppedSlider, let range = written(steppedSlider.range), let step = written(steppedSlider.step) {
            if offset == steppedSlider.range { value = "safeSliderRange(\(range), step: \(step))" }
            if offset == steppedSlider.step { value = "safeSliderStep(\(range), step: \(step))" }
        }
        return parameter.label.map { "\($0): \(value)" } ?? value
    }
    arguments += isolatedTitle?.trailingArguments(entry, firstIndex: firstIndex) ?? []
    return "(\(arguments.joined(separator: ", ")))"
}

private func steppedSliderOffsets(_ entry: APIEntry) -> (range: Int, step: Int)? {
    guard entry.owner == "Slider", entry.name == "init",
          let range = entry.parameters.firstIndex(where: { $0.label == "in" && $0.kind == .doubleRange }),
          let step = entry.parameters.firstIndex(where: { $0.label == "step" && $0.kind == .double }) else { return nil }
    return (range, step)
}

private func receiver(_ entry: APIEntry, isTyped: Bool) -> String {
    switch entry.result {
    case .text: "renderText(node.view(0), tokens)"
    case .image: "renderImage(node.view(0), tokens)"
    case .view where isTyped: "base"
    case .view: "renderView(node.view(0), tokens)"
    case .chartContent: "renderChartContent(node.view(0), tokens)"
    case .value: "node"
    }
}

let engineShapeReceivers: [(api: Int, function: String)] = [(api: -60, function: "enginePath"), (api: -61, function: "engineTransformedShape"), (api: -64, function: "engineCustomShape")]

private func constructor(_ entry: APIEntry) -> String {
    if entry.isProperty { return "\(entry.owner).\(entry.name)" }
    if entry.isStaticMember { return "\(entry.owner).\(entry.name)\(call(entry, firstIndex: 0))" }
    return "\(entry.owner)\(call(entry, firstIndex: 0))"
}

private func insettableShapeArgument(_ entry: APIEntry) -> Int? {
    entry.parameters.firstIndex { $0.kind == .insettableShape }.map { $0 + (entry.isInitializer ? 0 : 1) }
}

private func styleArgument(_ entry: APIEntry) -> Int? {
    entry.parameters.firstIndex { $0.kind == .styleValue }.map { $0 + (entry.isInitializer ? 0 : 1) }
}

private func styleIndexExpression(_ argument: Int) -> String {
    "node.int(\(argument)) ?? 0"
}

private func shapeNodeExpression(_ argument: Int) -> String {
    "node.view(\(argument))"
}

private func typeVariantExpression(_ entry: APIEntry) -> String? {
    let parts = [styleArgument(entry).map { "(\(styleIndexExpression($0)))" }, insettableShapeArgument(entry).map { "\(shapeNodeExpression($0)).api" }].compactMap { $0 }
    guard !parts.isEmpty else { return nil }
    return parts.joined(separator: " &* 1_031 &+ ")
}

private func insettableShapeSwitch(_ entry: APIEntry, index: Int, shapes: [(offset: Int, element: APIEntry)], body: String, empty: String) -> String {
    var output = "let shape = \(shapeNodeExpression(index))\n    switch shape.api {\n"
    for (shapeIndex, shape) in shapes {
        let checks = versionChecks(shape.availability, within: entry.availability)
        var block = "    case \(shapeIndex):\n"
        if !checks.isEmpty {
            block += "        guard #available(\(availabilityCondition(checks))) else { return \(empty) }\n"
        }
        block += "        let concreteShape = shape\(shapeIndex)(shape, tokens)\n        return \(body)\n"
        output += platformGuard(block, shape.availability, within: entry.availability)
    }
    output += "    default: return \(empty)\n    }"
    return output
}

private func expression(_ entry: APIEntry, plottables: [String: String] = [:], style: String? = nil, isUnaryContent: Bool = false, isTyped: Bool = false, isTypedContent: Bool = false) -> String {
    if entry.isStaticMember {
        return constructor(entry)
    }
    if let asset = packageAssetConstructor(entry) { return asset }
    if entry.isInitializer {
        return "\(entry.owner)\(call(entry, firstIndex: 0, plottables: plottables, style: style, isUnaryContent: isUnaryContent, isTypedContent: isTypedContent))"
    }
    return "\(receiver(entry, isTyped: isTyped)).\(entry.name)\(call(entry, firstIndex: 1, plottables: plottables, style: style))"
}

private func plottableGroups(_ entry: APIEntry) -> [(group: String, index: Int, types: [String])] {
    var seen = Set<String>()
    let firstIndex = entry.isInitializer ? 0 : 1
    return entry.parameters.enumerated().compactMap { offset, parameter in
        guard parameter.kind == .plottable, let group = parameter.group, seen.insert(group).inserted else { return nil }
        return (group, offset + firstIndex, parameter.acceptsDates ? datePlottableTypes : plottableTypes)
    }
}

private func combinations(_ choices: ArraySlice<[String]>) -> [[String]] {
    guard let last = choices.last else { return [[]] }
    return combinations(choices.dropLast()).flatMap { prefix in last.map { prefix + [$0] } }
}

private let unaryContentContainers: Set<String> = ["ScrollView"]

private func unaryContentBody(_ entry: APIEntry, _ shape: FunctionShape) -> String {
    let builders = entry.parameters.indices.filter { entry.parameters[$0].kind == .viewBuilder }
    guard builders.count == 1, let content = builders.first else { return shape.wrap(expression(entry)) }
    let single = shape.wrap(expression(entry, isUnaryContent: true))
    return "guard node.views(\(content)).count == 1 else { return \(shape.wrap(expression(entry))) }\n    return \(single)"
}

private func chartContentBody(_ entry: APIEntry) -> String {
    let groups = plottableGroups(entry)
    guard !groups.isEmpty else { return "AnyChartContent(\(expression(entry)))" }
    let subject = groups.map { "node.plottableKind(\($0.index))" }
    var output = "switch (\(subject.joined(separator: ", "))) {\n"
    let all = combinations(ArraySlice(groups.map(\.types)))
    for (offset, types) in all.enumerated() {
        let plottables = Dictionary(uniqueKeysWithValues: zip(groups.map(\.group), types))
        let pattern = types.map { ".\($0.lowercased())" }.joined(separator: ", ")
        let label = offset == all.count - 1 ? "default" : "case (\(pattern))"
        output += "    \(label): return AnyChartContent(\(expression(entry, plottables: plottables)))\n"
    }
    return output + "    }"
}

private func styleSwitch(_ entry: APIEntry, styleValues: [String: [String]], valueAvailability: [String: [String: Availability]], _ shape: FunctionShape) -> String {
    let firstIndex = entry.isInitializer ? 0 : 1
    guard let position = entry.parameters.firstIndex(where: { $0.kind == .styleValue }),
          let names = entry.parameters[position].valueType.flatMap({ styleValues[$0] }) else {
        return shape.empty
    }
    let versions = entry.parameters[position].valueType.flatMap { valueAvailability[$0] } ?? [:]
    func styled(_ name: String) -> String { shape.wrap(expression(entry, style: name, isTyped: shape.isModifier)) }
    let fallback = names.first { isUsable(versions[$0] ?? .everywhere, within: entry.availability) }.map(styled) ?? shape.empty
    var output = "switch \(styleIndexExpression(position + firstIndex)) {\n"
    output += switchBody(names.map { (styled($0), versions[$0] ?? .everywhere) }, within: entry.availability, fallback: fallback)
    return String(output.dropLast())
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
        output += caseLine("\(index)", built, since: entry.availability, otherwise: "nil")
    }
    output += "    default: return specialStyle(node, tokens)\n    }\n}\n"
    for (index, entry) in styles where entry.result == .view {
        output += "\n" + platformGuard("\(availabilityAttribute(entry.availability))@MainActor @inline(never)\nprivate func style\(index)(_ node: ViewNode, _ tokens: RenderContext) -> \(entry.owner) {\n    \(constructor(entry))\n}\n", entry.availability)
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
    valueAvailability: [String: [String: Availability]] = [:],
    typeAvailability: [String: Availability] = [:],
    shapeStyleConformers: Set<String> = [],
    optionSetTypes: Set<String> = []
) -> String {
    let callable = entries.enumerated().filter { $0.element.isCallable }
    let shapeInits = callable.filter { ($0.element.isInitializer || $0.element.isStaticMember) && shapeTypes[$0.element.owner] != nil }
    let insettableInits = shapeInits.filter { shapeTypes[$0.element.owner] == true }
    var output = "import Charts\nimport EngineVM\nimport Foundation\nimport SwiftUI\n\n"
    let lifecycle = callable.filter { $0.element.runsItsActionWithoutAUser }.map { String($0.offset) }
    output += "let swiftUIMaximumLineLimit = \(maximumLineLimit)\n\n"
    output += "let apisRunningTheirActionWithoutAUser: Set<Int> = [\(lifecycle.joined(separator: ", "))]\n\n"
    let elementContainers = callable.filter { $0.element.isInitializer && viewsListingTheirContentAsElements.contains($0.element.owner) }.map { String($0.offset) }
    output += "let apisListingTheirContentAsElements: Set<Int> = [\(elementContainers.joined(separator: ", "))]\n\n"
    for type in values.keys.sorted() {
        output += valueSwitch(
            type,
            names: values[type] ?? [],
            shapeStyleTypes: shapeStyleTypes,
            since: typeAvailability[type] ?? .everywhere,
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
            since: typeAvailability[type] ?? .everywhere,
            takesStyles: type == shapeStyleType,
            isOptionSet: optionSetTypes.contains(type)
        )
    }
    for type in computed.keys.sorted() {
        let typeVersion = typeAvailability[type] ?? .everywhere
        var function = "\(availabilityAttribute(typeVersion))@MainActor\nfunc \(valueNodeFunction(type))(_ node: ViewNode, _ tokens: RenderContext) -> \(type)? {\n"
        if values[type] != nil {
            function += "    if let id = node.staticValue { return \(valueFunction(type))(id, tokens) }\n"
        }
        function += "    switch node.api {\n"
        for (index, entry) in computed[type] ?? [] {
            function += caseLine("\(index)", "value\(index)(node, tokens)", since: entry.availability, within: typeVersion, otherwise: "nil")
        }
        function += type == "Color" ? "    default: return specialColor(node, tokens)\n    }\n}\n" : "    default: return nil\n    }\n}\n"
        output += platformGuard(function, typeVersion) + "\n"
    }
    output += styleNodeFunction(callable, shapeStyleConformers: shapeStyleConformers)
    output += "@MainActor\nfunc renderText(_ node: ViewNode, _ tokens: RenderContext) -> Text {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .text {
        output += caseLine("\(index)", "text\(index)(node, tokens)", since: entry.availability, otherwise: "Text(verbatim: \"\")")
    }
    output += "    default: return Text(verbatim: \"\")\n    }\n}\n\n"
    output += "@MainActor\nfunc renderImage(_ node: ViewNode, _ tokens: RenderContext) -> Image {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .image {
        output += caseLine("\(index)", "image\(index)(node, tokens)", since: entry.availability, otherwise: emptyImage)
    }
    output += "    case loadedImageAPI: return imageLoadedForTheProgram(tokens)\n"
    output += "    default: return \(emptyImage)\n    }\n}\n\n"
    output += buildFunction(callable)
    output += applyModifierFunction(callable)
    output += erasedModifierFunction(callable)
    output += typeVariantFunction(callable)
    output += typedContainerFunctions(callable)
    output += "@MainActor\nfunc renderChartContent(_ node: ViewNode, _ tokens: RenderContext) -> AnyChartContent {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .chartContent {
        output += caseLine("\(index)", "chart\(index)(node, tokens)", since: entry.availability, otherwise: "specialChartContent(node, tokens)")
    }
    output += "    default: return specialChartContent(node, tokens)\n    }\n}\n"
    output += "\n@MainActor\nfunc shapeArgument(_ node: ViewNode, _ tokens: RenderContext) -> AnyShape {\n    switch node.api {\n"
    for (index, entry) in shapeInits {
        output += caseLine("\(index)", "AnyShape(shape\(index)(node, tokens))", since: entry.availability, otherwise: "AnyShape(Rectangle())")
    }
    for engineShape in engineShapeReceivers {
        output += "    case \(engineShape.api): return AnyShape(\(engineShape.function)(node, tokens))\n"
    }
    output += "    default: return AnyShape(Rectangle())\n    }\n}\n"
    for (index, entry) in shapeInits {
        output += "\n" + platformGuard("\(availabilityAttribute(entry.availability))@MainActor @inline(never)\nprivate func shape\(index)(_ node: ViewNode, _ tokens: RenderContext) -> \(entry.owner) {\n    \(constructor(entry))\n}\n", entry.availability)
    }
    for (index, entry) in callable {
        let name: String
        let type: String
        let body: String
        switch entry.result {
        case .text: (name, type, body) = ("text\(index)", "Text", expression(entry))
        case .image: (name, type, body) = ("image\(index)", "Image", expression(entry))
        case .view:
            let shape = FunctionShape(entry)
            let bodyText: String
            if shapeProtocols.contains(entry.owner) {
                let receivers = shapeInits.filter { entry.owner != "InsettableShape" || shapeTypes[$0.element.owner] == true }
                var cases = "let shape = node.view(0)\n    switch shape.api {\n"
                for (shapeIndex, receiverShape) in receivers {
                    let drawn = shape.wrap("shape\(shapeIndex)(shape, tokens).\(entry.name)\(call(entry, firstIndex: 1))")
                    cases += caseLine("\(shapeIndex)", drawn, since: receiverShape.availability, within: entry.availability, otherwise: shape.empty)
                }
                if entry.owner == "Shape" {
                    for engineShape in engineShapeReceivers {
                        cases += "    case \(engineShape.api): return \(shape.wrap("\(engineShape.function)(shape, tokens).\(entry.name)\(call(entry, firstIndex: 1))"))\n"
                    }
                }
                bodyText = cases + "    default: return \(shape.empty)\n    }"
            } else if let shapeIndex = insettableShapeArgument(entry) {
                bodyText = insettableShapeSwitch(entry, index: shapeIndex, shapes: insettableInits, body: shape.wrap(expression(entry, isTyped: shape.isModifier)), empty: shape.empty)
            } else if entry.parameters.contains(where: { $0.kind == .styleValue }) {
                bodyText = styleSwitch(entry, styleValues: styleValues, valueAvailability: valueAvailability, shape)
            } else if unaryContentContainers.contains(entry.owner) && entry.isInitializer {
                bodyText = unaryContentBody(entry, shape)
            } else {
                bodyText = shape.wrap(expression(entry, isTyped: shape.isModifier))
            }
            output += "\n" + platformGuard("\(availabilityAttribute(entry.availability))\(shape.attributes)\nprivate func view\(index)\(shape.signature) {\n    \(bodyText)\n}\n", entry.availability)
            if let valueType = entry.valueType {
                output += "\n" + platformGuard("\(availabilityAttribute(entry.availability))@MainActor @inline(never)\nprivate func value\(index)(_ node: ViewNode, _ tokens: RenderContext) -> \(valueType)? {\n    \(valueCall(entry))\n}\n", entry.availability)
            }
            continue
        case .chartContent: (name, type, body) = ("chart\(index)", "AnyChartContent", chartContentBody(entry))
        case .value: (name, type, body) = ("value\(index)", "\(entry.valueType ?? entry.owner)?", valueCall(entry))
        }
        output += "\n" + platformGuard("\(availabilityAttribute(entry.availability))@MainActor @inline(never)\nprivate func \(name)(_ node: ViewNode, _ tokens: RenderContext) -> \(type) {\n    \(body)\n}\n", entry.availability)
    }
    return output
}

private let gridItemType = "GridItem"
private let adaptiveGridAxes = ["LazyVGrid": "horizontal", "LazyHGrid": "vertical"]

private func adaptiveGridAxis(_ entry: APIEntry) -> String? {
    guard entry.isInitializer, entry.parameters.first?.valueType == gridItemType else { return nil }
    return adaptiveGridAxes[entry.owner]
}

private func isChartContainer(_ entry: APIEntry) -> Bool {
    entry.isInitializer && entry.parameters.contains { $0.kind == .chartBuilder }
}

private func isControlEntry(_ entry: APIEntry) -> Bool {
    entry.parameters.contains { $0.kind.isControl } && !entry.runsItsActionWithoutAUser
}

private func isViewModifier(_ entry: APIEntry) -> Bool {
    entry.result == .view && !entry.isInitializer && !entry.isStaticMember && !shapeProtocols.contains(entry.owner)
}

private func takesViewValue(_ entry: APIEntry) -> Bool {
    entry.parameters.contains { $0.kind == .viewValue && $0.isSupported }
}

private func isTypedModifier(_ entry: APIEntry) -> Bool {
    isViewModifier(entry) && !takesViewValue(entry)
}

private func isErasedModifier(_ entry: APIEntry) -> Bool {
    entry.result == .view && !entry.isStaticMember && !shapeProtocols.contains(entry.owner) && takesViewValue(entry)
        && !isChartContainer(entry) && adaptiveGridAxis(entry) == nil && !(entry.parameters.contains { $0.kind == .styleValue || $0.kind == .insettableShape })
}

private func typedModifiers(_ callable: [(offset: Int, element: APIEntry)]) -> [(offset: Int, element: APIEntry)] {
    callable.filter { isTypedModifier($0.element) }
}

private enum FunctionKind {
    case erased
    case typedView
    case modifier
}

private struct FunctionShape {
    let kind: FunctionKind
    let isControl: Bool

    init(_ entry: APIEntry) {
        isControl = isControlEntry(entry)
        if isTypedModifier(entry) {
            kind = .modifier
        } else if isChartContainer(entry) || adaptiveGridAxis(entry) != nil || isErasedModifier(entry) {
            kind = .erased
        } else {
            kind = .typedView
        }
    }

    var isModifier: Bool { kind == .modifier }

    func wrap(_ view: String) -> String {
        switch kind {
        case .erased where isControl: "tokens.control(AnyView(\(view)), node)"
        case .erased: "AnyView(\(view))"
        case _ where isControl: "tokens.control(\(view), node, sink)"
        default: "sink.take(\(view))"
        }
    }

    var empty: String {
        kind == .erased ? "AnyView(EmptyView())" : "sink.take(EmptyView())"
    }

    var attributes: String {
        kind == .erased ? "@MainActor @inline(never)" : "@MainActor @inline(never) \(neverSpecialized)"
    }

    var signature: String {
        switch kind {
        case .erased: "(_ node: ViewNode, _ tokens: RenderContext) -> AnyView"
        case .typedView: "<S: ViewSink>(_ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result"
        case .modifier: "<V: View, S: ViewSink>(_ base: V, _ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result"
        }
    }
}

private let neverSpecialized = "@_semantics(\"optimize.sil.specialize.generic.never\")"
private let emptyTaken = "sink.take(EmptyView())"

private func buildFunction(_ callable: [(offset: Int, element: APIEntry)]) -> String {
    var output = "@MainActor @inline(never) \(neverSpecialized)\nfunc buildLeaf<S: ViewSink>(_ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .image {
        output += caseLine("\(index)", "sink.take(image\(index)(node, tokens))", since: entry.availability, otherwise: emptyTaken)
    }
    for (index, entry) in callable where entry.result == .text {
        let special = "sink.takeErased(specialView(node, tokens))"
        output += caseLine("\(index)", "tokens.erasesEachNode ? \(special) : sink.take(text\(index)(node, tokens))", since: entry.availability, otherwise: special)
    }
    for (index, entry) in callable where entry.result == .view && !isViewModifier(entry) && !isErasedModifier(entry) {
        output += caseLine("\(index)", buildDispatch(index, entry), since: entry.availability, otherwise: emptyTaken)
    }
    output += "    default: return specialBuild(node, tokens, sink)\n    }\n}\n\n"
    return output + chainStepFunction(callable)
}

private func chainStepFunction(_ callable: [(offset: Int, element: APIEntry)]) -> String {
    var output = "@MainActor\nfunc chainStep(_ node: ViewNode, _ tokens: RenderContext) -> ChainStep {\n    switch node.api {\n"
    for (index, entry) in typedModifiers(callable) {
        output += caseLine("\(index)", ownedChromeCall(entry, ".chain", receiverOnly: ".receiverOnly"), since: entry.availability, otherwise: ".unavailable")
    }
    for (index, entry) in callable where isErasedModifier(entry) {
        output += caseLine("\(index)", ownedChromeCall(entry, ".erased", receiverOnly: ".receiverOnly"), since: entry.availability, otherwise: ".unavailable")
    }
    output += "    default: return .leaf\n    }\n}\n\n"
    return output
}

private func erasedModifierFunction(_ callable: [(offset: Int, element: APIEntry)]) -> String {
    var output = "@MainActor\nfunc erasedModifier(_ node: ViewNode, _ tokens: RenderContext) -> AnyView? {\n    switch node.api {\n"
    for (index, entry) in callable where isErasedModifier(entry) {
        output += caseLine("\(index)", ownedChromeCall(entry, "view\(index)(node, tokens)", receiverOnly: "nil"), since: entry.availability, otherwise: "nil")
    }
    output += "    default: return nil\n    }\n}\n\n"
    return output
}

private func leafTypeVariantExpression(_ entry: APIEntry) -> String? {
    if shapeProtocols.contains(entry.owner) { return "node.view(0).api" }
    if unaryContentContainers.contains(entry.owner), entry.isInitializer,
       let content = entry.parameters.firstIndex(where: { $0.kind == .viewBuilder }) {
        return "(node.views(\(content)).count == 1 ? 1 : 0)"
    }
    return typeVariantExpression(entry)
}

private func typeVariantFunction(_ callable: [(offset: Int, element: APIEntry)]) -> String {
    var output = "@MainActor\nfunc typeVariant(_ node: ViewNode) -> Int {\n    switch node.api {\n"
    for (index, entry) in callable where entry.result == .view {
        let variant = isTypedModifier(entry) ? typeVariantExpression(entry) : FunctionShape(entry).kind == .typedView ? leafTypeVariantExpression(entry) : nil
        guard let variant else { continue }
        output += platformGuard("    case \(index): return \(variant)\n", entry.availability)
    }
    output += "    default: return 0\n    }\n}\n\n"
    return output
}

private func typedContentArgument(_ entry: APIEntry) -> Int? {
    guard entry.result == .view, entry.isInitializer, !entry.isStaticMember, FunctionShape(entry).kind == .typedView,
          !unaryContentContainers.contains(entry.owner), !shapeProtocols.contains(entry.owner), leafTypeVariantExpression(entry) == nil,
          !takesViewValue(entry) else { return nil }
    let builders = entry.parameters.indices.filter { entry.parameters[$0].kind == .viewBuilder }
    guard builders.count == 1, let builder = builders.first else { return nil }
    return builder
}

private func typedContainers(_ callable: [(offset: Int, element: APIEntry)]) -> [(offset: Int, element: APIEntry)] {
    callable.filter { typedContentArgument($0.element) != nil }
}

private func typedContainerFunctions(_ callable: [(offset: Int, element: APIEntry)]) -> String {
    var builders = "@MainActor\nfunc typedContentArgument(_ node: ViewNode) -> Int? {\n    switch node.api {\n"
    var apply = "@MainActor \(neverSpecialized)\nfunc applyContainer<C: View, S: ViewSink>(_ content: C, _ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {\n    switch node.api {\n"
    var functions = ""
    for (index, entry) in typedContainers(callable) {
        guard let builder = typedContentArgument(entry) else { continue }
        builders += caseLine("\(index)", "\(builder)", since: entry.availability, otherwise: "nil")
        apply += caseLine("\(index)", "container\(index)(content, node, tokens, sink)", since: entry.availability, otherwise: emptyTaken)
        let shape = FunctionShape(entry)
        functions += "\n" + platformGuard("\(availabilityAttribute(entry.availability))@MainActor @inline(never) \(neverSpecialized)\nprivate func container\(index)<C: View, S: ViewSink>(_ content: C, _ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {\n    \(shape.wrap(expression(entry, isTypedContent: true)))\n}\n", entry.availability)
    }
    builders += "    default: return nil\n    }\n}\n\n"
    apply += "    default: return sink.takeErased(unbridgedModifier(node))\n    }\n}\n"
    return builders + apply + functions + "\n"
}

private func buildDispatch(_ index: Int, _ entry: APIEntry) -> String {
    let function = "view\(index)"
    if let axis = adaptiveGridAxis(entry) {
        return "sink.takeErased(boundedAdaptiveGrid(node, tokens, along: .\(axis), \(function)(node, tokens)))"
    }
    if isChartContainer(entry) {
        return "sink.takeErased(tokens.chart(\(function)(node, tokens)))"
    }
    return "\(function)(node, tokens, sink)"
}

private func applyModifierFunction(_ callable: [(offset: Int, element: APIEntry)]) -> String {
    var output = "@MainActor \(neverSpecialized)\nfunc applyModifier<V: View, S: ViewSink>(_ base: V, _ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {\n    switch node.api {\n"
    for (index, entry) in typedModifiers(callable) {
        output += caseLine("\(index)", "view\(index)(base, node, tokens, sink)", since: entry.availability, otherwise: emptyTaken)
    }
    output += "    default: return sink.takeErased(unbridgedModifier(node))\n    }\n}\n\n"
    return output
}

private func ownedChromeCall(_ entry: APIEntry, _ call: String, receiverOnly: String) -> String {
    guard entry.owner == "View" else { return call }
    if modifiersActingOnTheNearestStack.contains(entry.name) {
        return "tokens.ownsNavigationStack ? \(call) : \(receiverOnly)"
    }
    if modifiersActingOnTheNearestPresentation.contains(entry.name) {
        return "tokens.ownsPresentation ? \(call) : \(receiverOnly)"
    }
    return call
}

private func isCappedLineLimit(_ entry: APIEntry, _ parameter: APIParameter) -> Bool {
    guard entry.owner == "View", entry.name == "lineLimit" else { return false }
    return parameter.kind == .intRange || (parameter.kind == .int && entry.parameters.contains { $0.label == "reservesSpace" })
}

private func packageAssetConstructor(_ entry: APIEntry) -> String? {
    guard entry.isInitializer, entry.owner == "Color" || entry.owner == "Image", entry.parameters.first?.kind == .string,
          let bundle = entry.parameters.firstIndex(where: { $0.isResourceBundle }),
          entry.parameters.dropFirst().allSatisfy({ $0.isResourceBundle || $0.label == "variableValue" }) else { return nil }
    let name = "(node.string(0) ?? \"\")"
    let bundleArgument = "node.argumentValue(\(bundle))"
    if entry.owner == "Color" {
        return "packageColor(\(name), \(bundleArgument), tokens)"
    }
    let variableValue = entry.parameters.firstIndex { $0.label == "variableValue" }.map { "node.double(\($0))" } ?? "nil"
    let isDecorative = entry.parameters.first?.label == "decorative"
    return "packageImage(\(name), \(bundleArgument), decorative: \(isDecorative), variableValue: \(variableValue), tokens)"
}
