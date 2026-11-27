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

let capabilityNamespaces = [locationNamespace]

private let errorDescriptionProperty = "errorDescription"

public func capabilityInterfaceLines() -> [String] {
    capabilityNamespaces.flatMap { namespace -> [String] in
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
        return lines
    }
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

final class CapabilityTypes {
    let coordinate: StructDecl
    let fix: StructDecl
    let failure: EnumDecl
    let outcome: StructDecl
    let nested: [String: TypeRef]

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
        self.nested = nested
    }

    func isDeclared(_ structure: StructDecl) -> Bool {
        structure === coordinate || structure === fix || structure === outcome
    }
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
        for structure in [made.coordinate, made.fix, made.outcome] {
            members[ObjectIdentifier(structure)] = NominalMembers()
        }
        for structure in [made.coordinate, made.fix] {
            equatableDeclarations[ObjectIdentifier(structure)] = EquatableDeclaration(position: 0, requiresHashable: false)
        }
        let failureTable = NominalMembers()
        failureTable.computed[errorDescriptionProperty] = errorDescriptionGetter(of: made.failure)
        members[ObjectIdentifier(made.failure)] = failureTable
        equatableDeclarations[ObjectIdentifier(made.failure)] = EquatableDeclaration(position: 0, requiresHashable: true)
        localizedErrorTypes.insert(ObjectIdentifier(made.failure))
        registerErrorType(.enumeration(made.failure))
        return made
    }

    private func errorDescriptionGetter(of failure: EnumDecl) -> FunctionDecl {
        let getter = FunctionDecl(name: errorDescriptionProperty, position: 0)
        let selfVariable = Variable(name: "self", isMutable: false, type: .enumeration(failure), owner: getter)
        getter.selfVariable = selfVariable
        getter.result = .optional(.string)
        let subject = Expr(.variable(selfVariable), type: selfVariable.type, position: 0)
        let cases = zip(failure.cases, locationNamespace.enumerations[0].cases).map { declared, written in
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
        return enumeration === capabilityTypes.failure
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

    private func moduleQualifiedName(_ written: String, at: Int32) -> ResolveAbort {
        failure(.unsupportedSyntax, at: at, item: "module-qualified name \(written)", alternative: "leave out the module name, as in Location.current()")
    }

    func capabilityNestedType(_ name: String, in namespace: CapabilityNamespace, at: Int32) throws -> TypeRef {
        guard let found = capabilities.nested[name] else {
            throw failure(.unknownName, at: at, item: "\(namespace.name).\(name)", alternative: locationAlternative)
        }
        return found
    }

    func capabilityMemberType(_ node: MemberTypeSyntax) throws -> TypeRef? {
        if let base = node.baseType.as(IdentifierTypeSyntax.self), base.genericArgumentClause == nil {
            if isUnshadowedModuleName(base.name.text) {
                throw moduleQualifiedName(text(of: node), at: position(of: node))
            }
            if isCapabilityNamespaceName(base.name.text), let namespace = capabilityNamespaces.first(where: { $0.name == base.name.text }) {
                return try capabilityNestedType(node.name.text, in: namespace, at: position(of: node.name))
            }
        }
        return nil
    }

    func rejectCapabilityNamespaceAsType(_ name: String, at: Int32) throws {
        guard isCapabilityNamespaceName(name) else { return }
        throw failure(.unsupportedType, at: at, item: "type \(name), a namespace with no values", alternative: "write Location.Fix, Location.Coordinate or Location.Failure")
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
            throw failure(.unsupportedSyntax, at: at, item: "\(namespace.name).\(name) used as a value", alternative: "call it, as in try await \(namespace.name).\(name)()")
        }
        throw failure(.unsupportedMember, at: at, item: "\(namespace.name).\(name)", alternative: locationAlternative)
    }

    func capabilityStaticCall(_ namespace: CapabilityNamespace, _ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        if capabilities.nested[name] != nil {
            return try nominalInitializer(try capabilityNestedType(name, in: namespace, at: at), callArguments, at: at)
        }
        guard namespace.functions.contains(where: { $0.name == name }) else {
            throw failure(.unsupportedMember, at: at, item: "\(namespace.name).\(name)(\(labelList(callArguments)))", alternative: locationAlternative)
        }
        guard callArguments.items.isEmpty else {
            throw failure(.wrongArguments, at: at, item: "\(namespace.name).\(name)(\(labelList(callArguments)))", alternative: "write \(namespace.name).\(name)() with no arguments")
        }
        switch (namespace.name, name) {
        case ("Location", "current"):
            return try currentLocation(at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "\(namespace.name).\(name)", alternative: locationAlternative)
        }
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
