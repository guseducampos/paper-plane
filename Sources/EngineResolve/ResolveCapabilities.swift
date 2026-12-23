import EngineDiagnostics
import EngineIR
import SwiftSyntax

public let capabilityModuleName = "Capabilities"

struct CapabilityField {
    let name: String
    let type: String
}

struct CapabilityStructure {
    let name: String
    let conformances: [String]
    let fields: [CapabilityField]
}

struct CapabilityCase {
    let name: String
    let errorDescription: String
}

struct CapabilityEnumeration {
    let name: String
    let conformances: [String]
    let cases: [CapabilityCase]
}

struct CapabilityFunction {
    let name: String
    let signature: String
}

struct CapabilityNamespace {
    let name: String
    let structures: [CapabilityStructure]
    let enumerations: [CapabilityEnumeration]
    let functions: [CapabilityFunction]
}

let hostNamespace = CapabilityNamespace(
    name: "Host",
    structures: [],
    enumerations: [
        CapabilityEnumeration(name: "Failure", conformances: ["Error", "Equatable", "LocalizedError"], cases: [
            CapabilityCase(name: "denied", errorDescription: "Host action access was denied."),
            CapabilityCase(name: "unavailable", errorDescription: "The host action is unavailable."),
        ]),
    ],
    functions: [
        CapabilityFunction(name: "sendPrompt", signature: "@MainActor static func (_ prompt: String) async throws -> Void"),
        CapabilityFunction(name: "emit", signature: "@MainActor static func (_ action: String, payload: String) async throws -> Void"),
        CapabilityFunction(name: "copy", signature: "@MainActor static func (_ text: String) async throws -> Void"),
        CapabilityFunction(name: "call", signature: "@MainActor static func (_ action: String, payload: Data) async throws -> Data"),
    ]
)

let hostDataNamespace = CapabilityNamespace(
    name: "HostData",
    structures: [],
    enumerations: [
        CapabilityEnumeration(name: "Failure", conformances: ["Error", "Equatable", "LocalizedError"], cases: [
            CapabilityCase(name: "denied", errorDescription: "Host data access was denied."),
            CapabilityCase(name: "unavailable", errorDescription: "The requested host data is unavailable."),
        ]),
    ],
    functions: [
        CapabilityFunction(name: "read", signature: "@MainActor static func (_ key: String) async throws -> Data"),
        CapabilityFunction(name: "text", signature: "@MainActor static func (_ key: String) async throws -> String"),
        CapabilityFunction(name: "next", signature: "@MainActor static func (_ key: String) async throws -> Data"),
    ]
)

let locationNamespace = CapabilityNamespace(
    name: "Location",
    structures: [
        CapabilityStructure(name: "Coordinate", conformances: ["Sendable", "Equatable"], fields: [
            CapabilityField(name: "latitude", type: "Double"),
            CapabilityField(name: "longitude", type: "Double"),
        ]),
        CapabilityStructure(name: "Fix", conformances: ["Sendable", "Equatable"], fields: [
            CapabilityField(name: "coordinate", type: "Coordinate"),
            CapabilityField(name: "horizontalAccuracy", type: "Double"),
            CapabilityField(name: "timestamp", type: "Date"),
        ]),
    ],
    enumerations: [
        CapabilityEnumeration(name: "Failure", conformances: ["Error", "Equatable", "LocalizedError"], cases: [
            CapabilityCase(name: "denied", errorDescription: "Location access was denied."),
            CapabilityCase(name: "unavailable", errorDescription: "The location is unavailable."),
        ]),
    ],
    functions: [
        CapabilityFunction(name: "current", signature: "@MainActor static func () async throws -> Fix"),
    ]
)

let hostFailureName = "HostFailure"
let hostFailureAlternative = "write HostFailure, as in catch let error as HostFailure or catch HostFailure.denied; Foundation, which SwiftUI imports, has a Host type of its own on macOS"

let capabilityNamespaces = [hostNamespace, hostDataNamespace, locationNamespace]

private let errorDescriptionProperty = "errorDescription"

public func capabilityInterfaceLines() -> [String] {
    var lines = capabilityNamespaces.flatMap { namespace -> [String] in
        let prefix = "\(capabilityModuleName).\(namespace.name)"
        var lines = ["\(prefix): enum"]
        for structure in namespace.structures {
            lines.append("\(prefix).\(structure.name): struct, \(structure.conformances.sorted().joined(separator: ", "))")
            lines += structure.fields.map { "\(prefix).\(structure.name).\($0.name): let \($0.type)" }
        }
        for enumeration in namespace.enumerations {
            lines.append("\(prefix).\(enumeration.name): enum, \(enumeration.conformances.sorted().joined(separator: ", "))")
            lines += enumeration.cases.map { "\(prefix).\(enumeration.name).\($0.name): case" }
            if enumeration.conformances.contains("LocalizedError") {
                lines.append("\(prefix).\(enumeration.name).\(errorDescriptionProperty): var String?")
                lines += enumeration.cases.map { "\(prefix).\(enumeration.name).\(errorDescriptionProperty)[\($0.name)]: \"\($0.errorDescription)\"" }
            }
        }
        lines += namespace.functions.map { "\(prefix).\($0.name): \($0.signature)" }
        if namespace.name == hostNamespace.name {
            lines.append("\(capabilityModuleName).\(hostFailureName): typealias \(namespace.name).Failure")
        }
        return lines
    }
    lines.append("\(capabilityModuleName).MetalShaderView: struct, View")
    lines.append("\(capabilityModuleName).MetalShaderView.init: init (fragment: String, time: Double = 0, touch: CGPoint = .zero, parameters: [Double] = [])")
    lines.append("\(capabilityModuleName).MetalShaderView.body: var some View")
    return lines
}

let coreLocationAlternative = "import Capabilities and write try await Location.current(); the host asks the user for permission"
let mapKitAlternative = "maps are not available yet; import Capabilities and show the coordinate from try await Location.current() with Text"

let importAlternatives: [String: String] = [
    "Combine": combineAlternative,
    "CoreLocation": coreLocationAlternative,
    "MapKit": mapKitAlternative,
]

let coreLocationNames = [
    "CLLocationManager", "CLLocation", "CLLocationCoordinate2D", "CLLocationManagerDelegate", "CLGeocoder", "CLPlacemark",
    "CLAuthorizationStatus", "CLLocationUpdate", "CLLocationDistance", "CLLocationDegrees", "CLCircularRegion", "CLHeading",
]

let mapKitNames = ["Map", "MKMapView", "MKCoordinateRegion", "MKMapItem", "MKLocalSearch", "Marker", "MapCameraPosition", "MapMarker", "MapPin", "MapAnnotation"]

extension Resolver {
    func capabilityNameAlternative(_ name: String) -> String? {
        if mapKitNames.contains(name) { return mapKitAlternative }
        if coreLocationNames.contains(name) { return coreLocationAlternative }
        return nil
    }

    func rejectOperatorOnACapabilityType(_ token: TokenSyntax, owner: TypeRef, at: Int32) {
        switch token.tokenKind {
        case .binaryOperator, .prefixOperator, .postfixOperator: break
        default: return
        }
        guard isCapabilityType(owner) else { return }
        let name = token.text
        report(
            .unsupportedSyntax,
            at: at,
            item: "operator \(name) declared in an extension of \(typeName(of: owner)), which Swift picks only where the operator is written directly, while !=, contains and onChange keep the module's own ==",
            alternative: "compare the fields you mean in a function with a name, as in func isNear(_ other: Location.Coordinate) -> Bool"
        )
    }

    private func isCapabilityType(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .structure(let structure): isCapabilityDeclared(structure)
        case .enumeration: isCapabilityFailure(type)
        default: false
        }
    }

    func unknownNameAlternative(_ name: String) -> String? {
        capabilityNameAlternative(name) ?? (importsSwiftUI ? pendingNameAlternatives[name] : nil)
    }
}

private let locationAlternative = "write try await Location.current(), which returns a Location.Fix with coordinate, horizontalAccuracy and timestamp"
private let hostDataAlternative = "write try await HostData.read(\"key\"), try await HostData.text(\"key\") or try await HostData.next(\"key\"), which waits for a newer value"
private let hostAlternative = "write try await Host.sendPrompt(\"...\"), try await Host.emit(\"name\", payload: \"...\"), try await Host.copy(\"...\") or try await Host.call(\"name\", payload: data), which returns the host's reply as Data"

private func capabilityAlternative(for namespace: CapabilityNamespace) -> String {
    switch namespace.name {
    case "Host": hostAlternative
    case "HostData": hostDataAlternative
    default: locationAlternative
    }
}

final class CapabilityTypes {
    let coordinate: StructDecl
    let fix: StructDecl
    let failure: EnumDecl
    let hostFailure: EnumDecl
    let hostDataFailure: EnumDecl
    let outcome: StructDecl
    let hostDataOutcome: StructDecl
    let nested: [String: TypeRef]
    let nestedByNamespace: [String: [String: TypeRef]]

    init() {
        var nested: [String: TypeRef] = [:]
        var structures: [String: StructDecl] = [:]
        for structure in locationNamespace.structures {
            let declaration = StructDecl(name: "\(locationNamespace.name).\(structure.name)")
            structures[structure.name] = declaration
            nested[structure.name] = .structure(declaration)
        }
        let enumeration = locationNamespace.enumerations[0]
        failure = EnumDecl(name: "\(locationNamespace.name).\(enumeration.name)")
        failure.cases = enumeration.cases.enumerated().map { EnumCaseDecl(name: $0.element.name, index: $0.offset, payload: []) }
        nested[enumeration.name] = .enumeration(failure)

        let hostEnum = hostNamespace.enumerations[0]
        hostFailure = EnumDecl(name: "\(hostNamespace.name).\(hostEnum.name)")
        hostFailure.cases = hostEnum.cases.enumerated().map { EnumCaseDecl(name: $0.element.name, index: $0.offset, payload: []) }

        let hostDataEnum = hostDataNamespace.enumerations[0]
        hostDataFailure = EnumDecl(name: "\(hostDataNamespace.name).\(hostDataEnum.name)")
        hostDataFailure.cases = hostDataEnum.cases.enumerated().map { EnumCaseDecl(name: $0.element.name, index: $0.offset, payload: []) }

        func type(of name: String) -> TypeRef {
            switch name {
            case "Double": .double
            case "Date": .date
            default: nested[name] ?? .void
            }
        }
        for structure in locationNamespace.structures {
            structures[structure.name]?.fields = structure.fields.map {
                StructField(name: $0.name, isMutable: false, type: type(of: $0.type), hasDefault: false)
            }
        }
        coordinate = structures["Coordinate"] ?? StructDecl(name: "Location.Coordinate")
        fix = structures["Fix"] ?? StructDecl(name: "Location.Fix")
        outcome = StructDecl(name: " LocationOutcome")
        outcome.fields = [
            StructField(name: "code", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "latitude", isMutable: false, type: .double, hasDefault: false),
            StructField(name: "longitude", isMutable: false, type: .double, hasDefault: false),
            StructField(name: "horizontalAccuracy", isMutable: false, type: .double, hasDefault: false),
            StructField(name: "timestamp", isMutable: false, type: .date, hasDefault: false),
        ]
        hostDataOutcome = StructDecl(name: " HostDataOutcome")
        hostDataOutcome.fields = [
            StructField(name: "code", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "bytes", isMutable: false, type: .array(.int), hasDefault: false),
            StructField(name: "text", isMutable: false, type: .string, hasDefault: false),
        ]
        self.nested = nested
        self.nestedByNamespace = [
            locationNamespace.name: nested,
            hostNamespace.name: [hostEnum.name: .enumeration(hostFailure)],
            hostDataNamespace.name: [hostDataEnum.name: .enumeration(hostDataFailure)],
        ]
    }

    func nested(_ name: String, in namespace: String) -> TypeRef? {
        nestedByNamespace[namespace]?[name]
    }

    func isDeclared(_ structure: StructDecl) -> Bool {
        structure === coordinate || structure === fix || structure === outcome || structure === hostDataOutcome
    }
}

public enum CapabilityNameUse: Sendable, Equatable {
    case data
    case event
    case call
}

public struct LiteralCapabilityName: Sendable, Equatable {
    public let use: CapabilityNameUse
    public let text: String
    public let offset: Int32
}

private enum HostDataCallKind: Int {
    case read = 0
    case text = 1
    case next = 2
}

private enum LocationOutcomeCode: Int {
    case fix = 0
    case denied = 1
    case unavailable = 2
    case cancelled = 3
}

extension Resolver {
    var capabilities: CapabilityTypes {
        if let capabilityTypes { return capabilityTypes }
        let made = CapabilityTypes()
        capabilityTypes = made
        for structure in [made.coordinate, made.fix, made.outcome, made.hostDataOutcome] {
            members[ObjectIdentifier(structure)] = NominalMembers()
        }
        for structure in [made.coordinate, made.fix] {
            equatableDeclarations[ObjectIdentifier(structure)] = EquatableDeclaration(position: 0, requiresHashable: false)
        }
        registerCapabilityFailure(made.failure, written: locationNamespace.enumerations[0])
        registerCapabilityFailure(made.hostFailure, written: hostNamespace.enumerations[0])
        registerCapabilityFailure(made.hostDataFailure, written: hostDataNamespace.enumerations[0])
        return made
    }

    private func registerCapabilityFailure(_ failure: EnumDecl, written: CapabilityEnumeration) {
        let failureTable = NominalMembers()
        failureTable.computed[errorDescriptionProperty] = errorDescriptionGetter(of: failure, written: written)
        members[ObjectIdentifier(failure)] = failureTable
        equatableDeclarations[ObjectIdentifier(failure)] = EquatableDeclaration(position: 0, requiresHashable: true)
        localizedErrorTypes.insert(ObjectIdentifier(failure))
        registerErrorType(.enumeration(failure))
    }

    private func errorDescriptionGetter(of failure: EnumDecl, written: CapabilityEnumeration) -> FunctionDecl {
        let getter = FunctionDecl(name: errorDescriptionProperty, position: 0)
        let selfVariable = Variable(name: "self", isMutable: false, type: .enumeration(failure), owner: getter)
        getter.selfVariable = selfVariable
        getter.result = .optional(.string)
        let subject = Expr(.variable(selfVariable), type: selfVariable.type, position: 0)
        let cases = zip(failure.cases, written.cases).map { declared, written in
            let text = Expr(.stringLiteral(written.errorDescription), type: .string, position: 0)
            return SwitchCase(
                patterns: [.enumCase(declared.index, [])],
                guardCondition: nil,
                body: [.returnValue(Expr(.optionalWrap(text), type: .optional(.string), position: 0), position: 0)]
            )
        }
        getter.body = [.switchOver(subject, cases, target: JumpTarget())]
        allFunctions.append(getter)
        persistentFunctions.insert(ObjectIdentifier(getter))
        return getter
    }

    func isCapabilityNamespaceName(_ name: String) -> Bool {
        importsCapabilities && capabilityNamespaces.contains { $0.name == name } && !isShadowedByProgram(name)
    }

    private func isUnshadowedModuleName(_ name: String) -> Bool {
        importsCapabilities && name == capabilityModuleName && !isShadowedByProgram(name)
    }

    func isCapabilityDeclared(_ structure: StructDecl) -> Bool {
        capabilityTypes?.isDeclared(structure) == true
    }

    func isCapabilityFailure(_ type: TypeRef) -> Bool {
        guard let capabilityTypes, case .enumeration(let enumeration) = solver.shallow(type) else { return false }
        return enumeration === capabilityTypes.failure || enumeration === capabilityTypes.hostFailure || enumeration === capabilityTypes.hostDataFailure
    }

    func capabilityNamespace(_ syntax: ExprSyntax) throws -> CapabilityNamespace? {
        if let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            let name = reference.baseName.text
            guard isCapabilityNamespaceName(name) else { return nil }
            return capabilityNamespaces.first { $0.name == name }
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base?.as(DeclReferenceExprSyntax.self),
           isUnshadowedModuleName(base.baseName.text) {
            throw moduleQualifiedName("\(capabilityModuleName).\(member.declName.baseName.text)", at: position(of: member))
        }
        return nil
    }

    func capabilityErrorNamespace(of syntax: ExprSyntax) throws -> CapabilityNamespace? {
        try syntax.as(MemberAccessExprSyntax.self)?.base.flatMap { try capabilityNamespace($0) }
    }

    private func moduleQualifiedName(_ written: String, at: Int32) -> ResolveAbort {
        failure(.unsupportedSyntax, at: at, item: "module-qualified name \(written)", alternative: "leave out the module name, as in Location.current()")
    }

    func capabilityNestedType(_ name: String, in namespace: CapabilityNamespace, at: Int32) throws -> TypeRef {
        guard let found = capabilities.nested(name, in: namespace.name) else {
            throw failure(.unknownName, at: at, item: "\(namespace.name).\(name)", alternative: capabilityAlternative(for: namespace))
        }
        return found
    }

    func capabilityTypeNamed(_ name: String) -> TypeRef? {
        guard importsCapabilities, name == hostFailureName else { return nil }
        return .enumeration(capabilities.hostFailure)
    }

    func rejectAmbiguousHostType(_ written: String, at: Int32) throws {
        guard importsSwiftUI, written.hasPrefix("\(hostNamespace.name).") else { return }
        throw failure(.unsupportedType, at: at, item: "type \(written), which Swift finds ambiguous next to SwiftUI", alternative: hostFailureAlternative)
    }

    func capabilityMemberType(_ node: MemberTypeSyntax) throws -> TypeRef? {
        if let base = node.baseType.as(IdentifierTypeSyntax.self), base.genericArgumentClause == nil {
            if isUnshadowedModuleName(base.name.text) {
                throw moduleQualifiedName(text(of: node), at: position(of: node))
            }
            if isCapabilityNamespaceName(base.name.text) { try rejectAmbiguousHostType(text(of: node), at: position(of: node)) }
            if isCapabilityNamespaceName(base.name.text), let namespace = capabilityNamespaces.first(where: { $0.name == base.name.text }) {
                return try capabilityNestedType(node.name.text, in: namespace, at: position(of: node.name))
            }
        }
        return nil
    }

    func rejectCapabilityNamespaceAsType(_ name: String, at: Int32) throws {
        guard isCapabilityNamespaceName(name), let namespace = capabilityNamespaces.first(where: { $0.name == name }) else { return }
        let suggestion: String
        switch namespace.name {
        case "Host": suggestion = "write HostFailure"
        case "HostData": suggestion = "write HostData.Failure"
        default: suggestion = "write Location.Fix, Location.Coordinate or Location.Failure"
        }
        throw failure(.unsupportedType, at: at, item: "type \(name), a namespace with no values", alternative: suggestion)
    }

    func rejectCapabilityStructureInitializer(_ structure: StructDecl, at: Int32) throws {
        guard isCapabilityDeclared(structure) else { return }
        throw failure(
            .unsupportedMember,
            at: at,
            item: "\(structure.name) initializer, which is internal to the \(capabilityModuleName) module",
            alternative: "get a fix from try await Location.current(), or declare your own struct for coordinates you write yourself"
        )
    }

    func capabilityStaticMember(_ namespace: CapabilityNamespace, _ name: String, at: Int32) throws -> Expr {
        if namespace.functions.contains(where: { $0.name == name }) {
            throw failure(.unsupportedSyntax, at: at, item: "\(namespace.name).\(name) used as a value", alternative: capabilityAlternative(for: namespace))
        }
        throw failure(.unsupportedMember, at: at, item: "\(namespace.name).\(name)", alternative: capabilityAlternative(for: namespace))
    }

    func capabilityStaticCall(_ namespace: CapabilityNamespace, _ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        if capabilities.nested(name, in: namespace.name) != nil {
            return try nominalInitializer(try capabilityNestedType(name, in: namespace, at: at), callArguments, at: at)
        }
        guard namespace.functions.contains(where: { $0.name == name }) else {
            throw failure(.unsupportedMember, at: at, item: "\(namespace.name).\(name)(\(labelList(callArguments)))", alternative: capabilityAlternative(for: namespace))
        }
        switch (namespace.name, name) {
        case ("Location", "current"):
            guard callArguments.items.isEmpty else {
                throw failure(.wrongArguments, at: at, item: "\(namespace.name).\(name)(\(labelList(callArguments)))", alternative: "write \(namespace.name).\(name)() with no arguments")
            }
            return try currentLocation(at: at)
        case ("HostData", "read"):
            guard callArguments.items.count == 1, callArguments.items[0].label == nil else {
                throw failure(.wrongArguments, at: at, item: "HostData.read(\(labelList(callArguments)))", alternative: hostDataAlternative)
            }
            let key = try capabilityArgument(callArguments.items[0], .string)
            recordCapabilityName(.data, callArguments.items[0])
            return try hostDataCall(key: key, kind: .read, at: at)
        case ("HostData", "text"):
            guard callArguments.items.count == 1, callArguments.items[0].label == nil else {
                throw failure(.wrongArguments, at: at, item: "HostData.text(\(labelList(callArguments)))", alternative: hostDataAlternative)
            }
            let key = try capabilityArgument(callArguments.items[0], .string)
            recordCapabilityName(.data, callArguments.items[0])
            return try hostDataCall(key: key, kind: .text, at: at)
        case ("HostData", "next"):
            guard callArguments.items.count == 1, callArguments.items[0].label == nil else {
                throw failure(.wrongArguments, at: at, item: "HostData.next(\(labelList(callArguments)))", alternative: hostDataAlternative)
            }
            let key = try capabilityArgument(callArguments.items[0], .string)
            recordCapabilityName(.data, callArguments.items[0])
            return try hostDataCall(key: key, kind: .next, at: at)
        case ("Host", "sendPrompt"):
            guard callArguments.items.count == 1, callArguments.items[0].label == nil else {
                throw failure(.wrongArguments, at: at, item: "Host.sendPrompt(\(labelList(callArguments)))", alternative: hostAlternative)
            }
            let prompt = try capabilityArgument(callArguments.items[0], .string)
            return try hostActionCall(tag: 0, first: prompt, second: Expr(.stringLiteral(""), type: .string, position: at), name: "Host.sendPrompt(_:)", at: at)
        case ("Host", "emit"):
            guard callArguments.items.count == 2, callArguments.items[0].label == nil, callArguments.items[1].label == "payload" else {
                throw failure(.wrongArguments, at: at, item: "Host.emit(\(labelList(callArguments)))", alternative: hostAlternative)
            }
            let action = try capabilityArgument(callArguments.items[0], .string)
            let payload = try capabilityArgument(callArguments.items[1], .string)
            recordCapabilityName(.event, callArguments.items[0])
            return try hostActionCall(tag: 1, first: action, second: payload, name: "Host.emit(_:payload:)", at: at)
        case ("Host", "copy"):
            guard callArguments.items.count == 1, callArguments.items[0].label == nil else {
                throw failure(.wrongArguments, at: at, item: "Host.copy(\(labelList(callArguments)))", alternative: hostAlternative)
            }
            let text = try capabilityArgument(callArguments.items[0], .string)
            return try hostActionCall(tag: 2, first: text, second: Expr(.stringLiteral(""), type: .string, position: at), name: "Host.copy(_:)", at: at)
        case ("Host", "call"):
            guard callArguments.items.count == 2, callArguments.items[0].label == nil, callArguments.items[1].label == "payload" else {
                throw failure(.wrongArguments, at: at, item: "Host.call(\(labelList(callArguments)))", alternative: hostAlternative)
            }
            let action = try capabilityArgument(callArguments.items[0], .string)
            let payload = try capabilityArgument(callArguments.items[1], .structure(json.data))
            recordCapabilityName(.call, callArguments.items[0])
            let started = library(.hostCallStart, [action, payload], .int, at: at)
            return try capabilityReply(
                started, asText: false, failing: capabilities.hostFailure, name: "Host.call(_:payload:)", alternative: hostAlternative, at: at
            )
        default:
            throw failure(.unsupportedMember, at: at, item: "\(namespace.name).\(name)", alternative: capabilityAlternative(for: namespace))
        }
    }

    private func capabilityArgument(_ item: CallArgument, _ type: TypeRef) throws -> Expr {
        try coerce(try expression(item.value, expected: type), to: type, syntax: item.value)
    }

    private func recordCapabilityName(_ use: CapabilityNameUse, _ item: CallArgument) {
        guard let literal = item.value.as(StringLiteralExprSyntax.self), let text = literal.representedLiteralValue else { return }
        capabilityNames.append(LiteralCapabilityName(use: use, text: text, offset: position(of: literal)))
    }

    private func hostDataCall(key: Expr, kind: HostDataCallKind, at: Int32) throws -> Expr {
        let started = library(.hostDataStart, [key, integerConstant(kind.rawValue, at: at)], .int, at: at)
        return try capabilityReply(
            started, asText: kind == .text, failing: capabilities.hostDataFailure, name: "HostData.\(kind)(_:)", alternative: hostDataAlternative, at: at
        )
    }

    private func capabilityReply(_ started: Expr, asText: Bool, failing failureType: EnumDecl, name: String, alternative: String, at: Int32) throws -> Expr {
        try requireAsyncContext(name, at: at)
        guard isCoveredByTry else {
            throw failure(.unhandledError, at: at, item: "call to \(name) can throw but is not marked with try", alternative: alternative)
        }
        try requireErrorHandled(at: at)
        let types = capabilities
        let dataStruct = json.data
        func local(_ type: TypeRef) -> Variable { Variable(name: "", isMutable: false, type: type, owner: currentFunction) }
        func read(_ variable: Variable) -> Expr { Expr(.variable(variable), type: variable.type, position: at) }
        func field(_ index: Int, _ type: TypeRef) -> Expr { Expr(.field(read(outcome), index), type: type, position: at) }
        let identifier = local(.int)
        let cancelled = local(.bool)
        let outcome = local(.structure(types.hostDataOutcome))
        let resultType: TypeRef = asText ? .string : .structure(dataStruct)
        let result = Variable(name: "", isMutable: true, type: resultType, owner: currentFunction)
        let code = field(0, .int)
        func codeIs(_ expected: LocationOutcomeCode) -> Condition {
            .boolean(Expr(.comparison(.equal, code, integerConstant(expected.rawValue, at: at)), type: .bool, position: at))
        }
        func thrownFailure(_ index: Int) -> Stmt {
            let value = Expr(.enumCase(failureType, index, []), type: .enumeration(failureType), position: at)
            let boxed = Expr(.enumCase(anyError, errorCaseIndex(of: .enumeration(failureType)) ?? 0, [value]), type: anyErrorType, position: at)
            return .throwError(storeError(boxed, at: at))
        }
        let cancellation = Expr(.structInit(cancellationError, []), type: .structure(cancellationError), position: at)
        let boxedCancellation = Expr(.enumCase(anyError, errorCaseIndex(of: .structure(cancellationError)) ?? 0, [cancellation]), type: anyErrorType, position: at)
        let payloadValue = asText
            ? field(2, .string)
            : Expr(.structInit(dataStruct, [field(1, .array(.int))]), type: .structure(dataStruct), position: at)
        return Expr(.viewStatements([
            .declare(identifier, started),
            .declare(cancelled, Expr(.builtin(.taskSleep, [integerConstant(0, at: at)]), type: .bool, position: at)),
            .declare(outcome, library(.hostDataFinish, [read(identifier), read(cancelled)], .structure(types.hostDataOutcome), at: at)),
            .ifElse([codeIs(.cancelled)], then: [.throwError(storeError(boxedCancellation, at: at))], otherwise: []),
            .ifElse([codeIs(.denied)], then: [thrownFailure(0)], otherwise: []),
            .ifElse([codeIs(.unavailable)], then: [thrownFailure(1)], otherwise: []),
            .assign(target: read(result), value: payloadValue, position: at),
        ], result: result), type: resultType, position: at)
    }

    private func hostActionCall(tag: Int, first: Expr, second: Expr, name: String, at: Int32) throws -> Expr {
        try requireAsyncContext(name, at: at)
        guard isCoveredByTry else {
            throw failure(.unhandledError, at: at, item: "call to \(name) can throw but is not marked with try", alternative: hostAlternative)
        }
        try requireErrorHandled(at: at)
        let types = capabilities
        func local(_ type: TypeRef) -> Variable { Variable(name: "", isMutable: false, type: type, owner: currentFunction) }
        func read(_ variable: Variable) -> Expr { Expr(.variable(variable), type: variable.type, position: at) }
        let identifier = local(.int)
        let cancelled = local(.bool)
        let codeVar = local(.int)
        let code = read(codeVar)
        func codeIs(_ expected: LocationOutcomeCode) -> Condition {
            .boolean(Expr(.comparison(.equal, code, integerConstant(expected.rawValue, at: at)), type: .bool, position: at))
        }
        func thrownFailure(_ index: Int) -> Stmt {
            let value = Expr(.enumCase(types.hostFailure, index, []), type: .enumeration(types.hostFailure), position: at)
            let boxed = Expr(.enumCase(anyError, errorCaseIndex(of: .enumeration(types.hostFailure)) ?? 0, [value]), type: anyErrorType, position: at)
            return .throwError(storeError(boxed, at: at))
        }
        let cancellation = Expr(.structInit(cancellationError, []), type: .structure(cancellationError), position: at)
        let boxedCancellation = Expr(.enumCase(anyError, errorCaseIndex(of: .structure(cancellationError)) ?? 0, [cancellation]), type: anyErrorType, position: at)
        let dummy = Variable(name: "", isMutable: false, type: .void, owner: currentFunction)
        return Expr(.viewStatements([
            .declare(identifier, library(.hostActionStart, [integerConstant(tag, at: at), first, second], .int, at: at)),
            .declare(cancelled, Expr(.builtin(.taskSleep, [integerConstant(0, at: at)]), type: .bool, position: at)),
            .declare(codeVar, library(.hostActionFinish, [read(identifier), read(cancelled)], .int, at: at)),
            .ifElse([codeIs(.cancelled)], then: [.throwError(storeError(boxedCancellation, at: at))], otherwise: []),
            .ifElse([codeIs(.denied)], then: [thrownFailure(0)], otherwise: []),
            .ifElse([codeIs(.unavailable)], then: [thrownFailure(1)], otherwise: []),
        ], result: dummy), type: .void, position: at)
    }

    private func currentLocation(at: Int32) throws -> Expr {
        try requireAsyncContext("Location.current()", at: at)
        guard isCoveredByTry else {
            throw failure(.unhandledError, at: at, item: "call to Location.current() can throw but is not marked with try", alternative: "write try await Location.current()")
        }
        try requireErrorHandled(at: at)
        let types = capabilities
        func local(_ type: TypeRef) -> Variable { Variable(name: "", isMutable: false, type: type, owner: currentFunction) }
        func read(_ variable: Variable) -> Expr { Expr(.variable(variable), type: variable.type, position: at) }
        func field(_ index: Int, _ type: TypeRef) -> Expr { Expr(.field(read(outcome), index), type: type, position: at) }
        let identifier = local(.int)
        let cancelled = local(.bool)
        let outcome = local(.structure(types.outcome))
        let result = Variable(name: "", isMutable: true, type: .structure(types.fix), owner: currentFunction)
        let code = field(0, .int)
        func codeIs(_ expected: LocationOutcomeCode) -> Condition {
            .boolean(Expr(.comparison(.equal, code, integerConstant(expected.rawValue, at: at)), type: .bool, position: at))
        }
        func thrownFailure(_ index: Int) -> Stmt {
            let value = Expr(.enumCase(types.failure, index, []), type: .enumeration(types.failure), position: at)
            let boxed = Expr(.enumCase(anyError, errorCaseIndex(of: .enumeration(types.failure)) ?? 0, [value]), type: anyErrorType, position: at)
            return .throwError(storeError(boxed, at: at))
        }
        let cancellation = Expr(.structInit(cancellationError, []), type: .structure(cancellationError), position: at)
        let boxedCancellation = Expr(.enumCase(anyError, errorCaseIndex(of: .structure(cancellationError)) ?? 0, [cancellation]), type: anyErrorType, position: at)
        let coordinate = Expr(.structInit(types.coordinate, [field(1, .double), field(2, .double)]), type: .structure(types.coordinate), position: at)
        let fix = Expr(.structInit(types.fix, [coordinate, field(3, .double), field(4, .date)]), type: .structure(types.fix), position: at)
        return Expr(.viewStatements([
            .declare(identifier, library(.locationStart, [], .int, at: at)),
            .declare(cancelled, Expr(.builtin(.taskSleep, [integerConstant(0, at: at)]), type: .bool, position: at)),
            .declare(outcome, library(.locationFinish, [read(identifier), read(cancelled)], .structure(types.outcome), at: at)),
            .ifElse([codeIs(.cancelled)], then: [.throwError(storeError(boxedCancellation, at: at))], otherwise: []),
            .ifElse([codeIs(.denied)], then: [thrownFailure(0)], otherwise: []),
            .ifElse([codeIs(.unavailable)], then: [thrownFailure(1)], otherwise: []),
            .assign(target: read(result), value: fix, position: at),
        ], result: result), type: result.type, position: at)
    }
}
