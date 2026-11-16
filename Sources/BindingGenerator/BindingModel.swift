public struct BindingModel {
    public var entries: [APIEntry]
    public var concreteMethods: [String: [String]]
    public var viewMemberNames: [String]
    public var chartsViewMemberNames: [String]
    public var values: [String: [String]]
    public var styleValues: [String: [String]]
    public var shapeStyleTypes: [String: String]
    public var shapeTypes: [String: Bool]
    public var valueAvailability: [String: [String: Availability]]
    public var typeAvailability: [String: Availability]
    public var shapeStyleConformers: Set<String>
    public var firstClassValueTypes: Set<String>
    public var optionSetTypes: Set<String>

    public init(_ reader: InterfaceReader) {
        entries = reader.entries
        concreteMethods = reader.concreteMethods
        viewMemberNames = reader.viewMemberNames
        chartsViewMemberNames = reader.chartsViewMemberNames
        values = reader.values
        styleValues = reader.styleValues
        shapeStyleTypes = reader.shapeStyleTypes
        shapeTypes = reader.shapeTypes
        valueAvailability = reader.valueAvailability.mapValues { $0.mapValues { Availability(onBoth: $0) } }
        typeAvailability = reader.typeAvailability.mapValues { Availability(onBoth: $0) }
        shapeStyleConformers = reader.shapeStyleConformers
        firstClassValueTypes = reader.firstClassValueTypes
        optionSetTypes = reader.optionSetTypes
    }

    public init(macOS: InterfaceReader, iOS: InterfaceReader) {
        let readers: [InterfacePlatform: InterfaceReader] = [.macOS: macOS, .iOS: iOS]
        entries = mergedEntries(readers)
        concreteMethods = macOS.concreteMethods.merging(iOS.concreteMethods) { Array(Set($0).union($1)).sorted() }
        let memberNames = Set(macOS.viewMemberNames).union(iOS.viewMemberNames)
        viewMemberNames = memberNames.sorted()
        chartsViewMemberNames = Set(macOS.chartsViewMemberNames).union(iOS.chartsViewMemberNames).subtracting(memberNames).sorted()
        values = mergedNames(macOS.values, iOS.values)
        styleValues = mergedNames(macOS.styleValues, iOS.styleValues)
        shapeStyleTypes = macOS.shapeStyleTypes.merging(iOS.shapeStyleTypes) { first, _ in first }
        shapeTypes = macOS.shapeTypes.merging(iOS.shapeTypes) { first, _ in first }
        shapeStyleConformers = macOS.shapeStyleConformers.union(iOS.shapeStyleConformers)
        firstClassValueTypes = macOS.firstClassValueTypes.union(iOS.firstClassValueTypes)
        optionSetTypes = macOS.optionSetTypes.union(iOS.optionSetTypes)
        typeAvailability = mergedTypeAvailability(readers)
        valueAvailability = mergedValueAvailability(readers, values: values.merging(styleValues) { first, _ in first })
        withdrawTypesWithoutValues()
    }

    private mutating func withdrawTypesWithoutValues() {
        for (type, names) in values {
            var availability = typeAvailability[type] ?? .everywhere
            for platform in InterfacePlatform.allCases where availability[platform].isAvailable {
                let hasValue = names.contains { (valueAvailability[type]?[$0] ?? .everywhere)[platform].isAvailable }
                let hasComputedValue = entries.contains { $0.isCallable && $0.valueType == type && $0.availability[platform].isAvailable }
                if !hasValue, !hasComputedValue {
                    availability[platform] = .unavailable
                }
            }
            typeAvailability[type] = availability == .everywhere ? nil : availability
        }
    }

    var tableValues: [String: [String]] {
        values.merging(styleValues) { first, _ in first }
    }
}

private func mergedNames(_ first: [String: [String]], _ second: [String: [String]]) -> [String: [String]] {
    first.merging(second) { a, b in
        Array(Set(a).union(b)).sorted { $0.replacingOccurrences(of: "`", with: "") < $1.replacingOccurrences(of: "`", with: "") }
    }
}

private func mergedEntries(_ readers: [InterfacePlatform: InterfaceReader]) -> [APIEntry] {
    var merged: [String: APIEntry] = [:]
    for platform in InterfacePlatform.allCases {
        for entry in readers[platform]?.entries ?? [] {
            var combined = merged[entry.signature] ?? {
                var fresh = entry
                fresh.platforms = Availability(macOS: .unavailable, iOS: .unavailable)
                return fresh
            }()
            combined.platforms?[platform] = PlatformVersion(introduced: entry.introduced)
            merged[entry.signature] = combined
        }
    }
    return merged.keys.sorted().compactMap { merged[$0] }
}

private func mergedTypeAvailability(_ readers: [InterfacePlatform: InterfaceReader]) -> [String: Availability] {
    let declared = readers.values.reduce(into: Set<String>()) { $0.formUnion($1.declaredTypes) }
    var result: [String: Availability] = [:]
    for type in declared {
        var availability = Availability.everywhere
        for platform in InterfacePlatform.allCases {
            guard let reader = readers[platform] else { continue }
            availability[platform] = reader.declaredTypes.contains(type)
                ? PlatformVersion(introduced: reader.typeAvailability[type])
                : .unavailable
        }
        if availability != .everywhere {
            result[type] = availability
        }
    }
    return result
}

private func mergedValueAvailability(_ readers: [InterfacePlatform: InterfaceReader], values: [String: [String]]) -> [String: [String: Availability]] {
    var result: [String: [String: Availability]] = [:]
    for (type, names) in values {
        for name in names {
            var availability = Availability.everywhere
            for platform in InterfacePlatform.allCases {
                guard let reader = readers[platform] else { continue }
                let present = reader.values[type]?.contains(name) == true || reader.styleValues[type]?.contains(name) == true
                availability[platform] = present ? PlatformVersion(introduced: reader.valueAvailability[type]?[name]) : .unavailable
            }
            if availability != .everywhere {
                result[type, default: [:]][name] = availability
            }
        }
    }
    return result
}
