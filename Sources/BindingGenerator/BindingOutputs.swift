public let apiTablePath = "Sources/EngineResolve/Generated/SwiftUIAPI.swift"
public let bridgePath = "Sources/EngineSwiftUI/Generated/SwiftUIBridge.swift"

public let bindingFrameworks = ["SwiftUICore", "SwiftUI", "Charts"]
private let frameworks = bindingFrameworks

public func frameworkInterfaces(sdk: String, platform: InterfacePlatform = .macOS) -> [String] {
    frameworks.map { name in
        switch platform {
        case .macOS: "\(sdk)/System/Library/Frameworks/\(name).framework/Versions/A/Modules/\(name).swiftmodule/arm64e-apple-macos.swiftinterface"
        case .iOS: "\(sdk)/System/Library/Frameworks/\(name).framework/Modules/\(name).swiftmodule/arm64e-apple-ios.swiftinterface"
        }
    }
}

public let sdkNames: [InterfacePlatform: String] = [.macOS: "macosx", .iOS: "iphoneos"]

public struct BindingOutputs {
    public let files: [(path: String, text: String)]
    public let entryCount: Int
    public let callableCount: Int
}

public func bindingModel(macOSInterfaces: [String], iOSInterfaces: [String]) -> BindingModel? {
    guard macOSInterfaces.count == frameworks.count, iOSInterfaces.count == frameworks.count else { return nil }
    var macOS = InterfaceReader(platform: .macOS)
    macOS.read(macOSInterfaces, modules: frameworks)
    var iOS = InterfaceReader(platform: .iOS)
    iOS.read(iOSInterfaces, modules: frameworks)
    return BindingModel(macOS: macOS, iOS: iOS)
}

public func bindingOutputs(macOSInterfaces: [String], iOSInterfaces: [String]) -> BindingOutputs? {
    bindingModel(macOSInterfaces: macOSInterfaces, iOSInterfaces: iOSInterfaces).map(bindingOutputs)
}

public func bindingOutputs(_ model: BindingModel) -> BindingOutputs {
    BindingOutputs(
        files: [(apiTablePath, writeAPITable(model)), (bridgePath, writeBridge(model))],
        entryCount: model.entries.count,
        callableCount: model.entries.filter(\.isCallable).count
    )
}

public func writeAPITable(_ model: BindingModel) -> String {
    writeAPITable(
        model.entries,
        concreteMethods: model.concreteMethods,
        viewMemberNames: model.viewMemberNames,
        chartsViewMemberNames: model.chartsViewMemberNames,
        values: model.tableValues,
        shapeStyleTypes: model.shapeStyleTypes,
        shapeTypes: model.shapeTypes,
        valueAvailability: model.valueAvailability,
        shapeStyleConformers: model.shapeStyleConformers,
        firstClassValueTypes: model.firstClassValueTypes,
        optionSetTypes: model.optionSetTypes
    )
}

public func writeBridge(_ model: BindingModel) -> String {
    writeBridge(
        model.entries,
        styleValues: model.styleValues,
        values: model.values,
        shapeStyleTypes: model.shapeStyleTypes,
        shapeTypes: model.shapeTypes,
        valueAvailability: model.valueAvailability,
        typeAvailability: model.typeAvailability,
        shapeStyleConformers: model.shapeStyleConformers,
        optionSetTypes: model.optionSetTypes
    )
}
