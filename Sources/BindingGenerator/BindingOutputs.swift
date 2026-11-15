public let apiTablePath = "Sources/EngineResolve/Generated/SwiftUIAPI.swift"
public let bridgePath = "Sources/EngineSwiftUI/Generated/SwiftUIBridge.swift"

public let bindingFrameworks = ["SwiftUICore", "SwiftUI", "Charts"]
private let frameworks = bindingFrameworks

public func frameworkInterfaces(sdk: String) -> [String] {
    frameworks.map { name in
        "\(sdk)/System/Library/Frameworks/\(name).framework/Versions/A/Modules/\(name).swiftmodule/arm64e-apple-macos.swiftinterface"
    }
}

public struct BindingOutputs {
    public let files: [(path: String, text: String)]
    public let entryCount: Int
    public let callableCount: Int
}

public func bindingOutputs(interfaces: [String]) -> BindingOutputs? {
    guard interfaces.count == frameworks.count else { return nil }
    var reader = InterfaceReader()
    reader.read(interfaces, modules: frameworks)
    return BindingOutputs(
        files: [(apiTablePath, writeAPITable(reader.entries, concreteMethods: reader.concreteMethods, viewMemberNames: reader.viewMemberNames, chartsViewMemberNames: reader.chartsViewMemberNames, values: reader.values.merging(reader.styleValues) { first, _ in first }, shapeStyleTypes: reader.shapeStyleTypes, shapeTypes: reader.shapeTypes, valueAvailability: reader.valueAvailability, shapeStyleConformers: reader.shapeStyleConformers, firstClassValueTypes: reader.firstClassValueTypes, optionSetTypes: reader.optionSetTypes)), (bridgePath, writeBridge(reader.entries, styleValues: reader.styleValues, values: reader.values, shapeStyleTypes: reader.shapeStyleTypes, shapeTypes: reader.shapeTypes, valueAvailability: reader.valueAvailability, typeAvailability: reader.typeAvailability, shapeStyleConformers: reader.shapeStyleConformers, optionSetTypes: reader.optionSetTypes))],
        entryCount: reader.entries.count,
        callableCount: reader.entries.filter(\.isCallable).count
    )
}
