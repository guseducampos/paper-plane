import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let hashableSwiftUIValues: Set<String> = ["Color", "Font", "Angle"]

struct DeclaredConformances {
    var view = false
    var identifiable = false
    var equatable = false
    var hashable = false
    var comparable = false
    var caseIterable = false
    var error = false
    var localizedError = false
    var decodable = false
    var encodable = false
    var codingKey = false
    var style: CustomStyleKind?
    var viewModifier = false
    var shape = false
    var rawType: TypeRef?
    var unsupported: [String] = []
    var unsupportedPosition: Int32?
    var misplacedRawType: String?
    var firstIsUnsupported = false
    var repeated: [String] = []
    var redundant: [(name: String, position: Int32)] = []
    var programProtocols: [(name: String, position: Int32)] = []
    var rawTypesInExtensions: [(name: String, position: Int32)] = []
    var extensionPositions: [String: Int32] = [:]

    func position(of name: String) -> Int32? {
        extensionPositions[name]
    }

    var decodablePosition: Int32? {
        position(of: "Decodable") ?? position(of: "Codable") ?? position(of: "CodingKey")
    }

    var encodablePosition: Int32? {
        position(of: "Encodable") ?? position(of: "Codable")
    }

    var equatablePosition: Int32? {
        hashable ? position(of: "Hashable") : position(of: "Equatable") ?? position(of: "Comparable")
    }
}

struct ExtensionConformance {
    let extensionID: SyntaxIdentifier
    let inherited: [InheritedTypeSyntax]
}

enum RawValue: Hashable {
    case integer(Int)
    case string(String)
}

struct EnumDeclaration {
    let position: Int32
    let access: AccessRank
}

struct EquatableDeclaration {
    let position: Int32
    let requiresHashable: Bool
}

extension Resolver {
    func collectExtensionConformances(_ declarations: [DeclSyntax]) {
        for declaration in declarations {
            guard let node = declaration.as(ExtensionDeclSyntax.self), let clause = node.inheritanceClause,
                  node.genericWhereClause == nil, let key = extendedTypeKey(node.extendedType) else { continue }
            extensionConformances[key, default: []].append(ExtensionConformance(extensionID: node.id, inherited: Array(clause.inheritedTypes)))
        }
    }

    private func extendedTypeKey(_ type: TypeSyntax) -> String? {
        if let identifier = type.as(IdentifierTypeSyntax.self) {
            return identifier.genericArgumentClause == nil ? identifier.name.text : nil
        }
        guard let member = type.as(MemberTypeSyntax.self), member.genericArgumentClause == nil,
              let base = extendedTypeKey(member.baseType) else { return nil }
        return "\(base).\(member.name.text)"
    }

    func takeExtensionConformances(of qualifiedName: String) -> [InheritedTypeSyntax] {
        guard let found = extensionConformances.removeValue(forKey: qualifiedName) else { return [] }
        for conformance in found {
            mergedExtensionConformances.insert(conformance.extensionID)
        }
        return found.flatMap(\.inherited)
    }

    func declaredConformances(_ inheritance: InheritanceClauseSyntax?, extensions: [InheritedTypeSyntax] = [], declaredTypes: Set<String>, isEnum: Bool) -> DeclaredConformances {
        var found = DeclaredConformances()
        var seen: Set<String> = []
        let own = Array(inheritance?.inheritedTypes ?? [])
        for (index, inherited) in (own + extensions).enumerated() {
            let name = text(of: inherited.type)
            let isExtension = index >= own.count
            guard seen.insert(name).inserted else {
                if isExtension {
                    found.redundant.append((name, position(of: inherited.type)))
                } else {
                    found.repeated.append(name)
                }
                continue
            }
            if isExtension {
                found.extensionPositions[name] = position(of: inherited.type)
                if isEnum, name == "String" || name == "Int", !declaredTypes.contains(name) {
                    found.rawTypesInExtensions.append((name, position(of: inherited.type)))
                    continue
                }
            }
            let isFirstOfOwn = !isExtension && index == 0
            if programProtocols[name] != nil {
                if rejectsConformanceAcrossModules(to: name, at: position(of: inherited.type)) { continue }
                found.programProtocols.append((name, position(of: inherited.type)))
                continue
            }
            guard !declaredTypes.contains(name) else {
                found.unsupported.append(name)
                found.unsupportedPosition = found.unsupportedPosition ?? position(of: inherited.type)
                found.firstIsUnsupported = found.firstIsUnsupported || isFirstOfOwn
                continue
            }
            switch name {
            case "View" where importsSwiftUI && !isEnum: found.view = true
            case "Identifiable": found.identifiable = true
            case "Equatable": found.equatable = true
            case "Hashable": found.hashable = true
            case "Comparable": found.comparable = true
            case "CaseIterable" where isEnum: found.caseIterable = true
            case "Error": found.error = true
            case "LocalizedError" where importsSwiftUI:
                found.error = true
                found.localizedError = true
            case "Decodable": found.decodable = true
            case "Encodable": found.encodable = true
            case "Codable":
                found.decodable = true
                found.encodable = true
            case "CodingKey" where isEnum: found.codingKey = true
            case "LabelStyle" where importsSwiftUI && !isEnum && found.style == nil: found.style = .label
            case "ButtonStyle" where importsSwiftUI && !isEnum && found.style == nil: found.style = .button
            case "ViewModifier" where importsSwiftUI && !isEnum && !found.view: found.viewModifier = true
            case "Shape" where importsSwiftUI && !isEnum && !found.view && !found.shape: found.shape = true
            case "String" where isEnum && isFirstOfOwn: found.rawType = .string
            case "Int" where isEnum && isFirstOfOwn: found.rawType = .int
            case "String" where isEnum, "Int" where isEnum: found.misplacedRawType = name
            default:
                found.unsupported.append(name)
                found.unsupportedPosition = found.unsupportedPosition ?? position(of: inherited.type)
                found.firstIsUnsupported = found.firstIsUnsupported || isFirstOfOwn
            }
        }
        return found
    }

    func registerProgramConformances(_ conformances: DeclaredConformances, of type: TypeRef, checksGenerics: Bool, at: Int32) {
        for (name, position) in conformances.programProtocols {
            guard checksGenerics else {
                report(.unsupportedSyntax, at: position, item: "generic type conforming to the protocol \(name)", alternative: "conform a type without generic parameters")
                continue
            }
            registerProgramConformance(type, to: name, at: position)
        }
    }

    func reportUnsupportedConformances(_ conformances: DeclaredConformances, at position: Int32) {
        for name in conformances.repeated {
            report(.typeMismatch, at: position, item: "duplicate inheritance from '\(name)'")
        }
        for (name, at) in conformances.redundant {
            report(.typeMismatch, at: at, item: "redundant conformance to protocol '\(name)'", alternative: "declare each conformance once, on the type or in one extension")
        }
        for (name, at) in conformances.rawTypesInExtensions {
            report(.typeMismatch, at: at, item: "raw type '\(name)' in an extension", alternative: "write the raw type first in the enum's own declaration, as in enum Level: \(name)")
        }
        if let name = conformances.misplacedRawType {
            report(.typeMismatch, at: position, item: "raw type '\(name)' must appear first in the enum inheritance clause")
        }
        guard !conformances.unsupported.isEmpty else { return }
        report(
            .unsupportedSyntax,
            at: conformances.unsupportedPosition ?? position,
            item: unsupportedConformanceItem(conformances.unsupported),
            alternative: unsupportedConformanceAlternative(conformances.unsupported)
        )
    }

    private func unsupportedConformanceItem(_ names: [String]) -> String {
        if names.contains("InsettableShape") {
            return "conformance to InsettableShape, which the engine does not support yet"
        }
        if names.contains("Shape") {
            return "conformance to Shape here: a custom shape must be a struct whose only conformance is Shape"
        }
        return "conformance to \(names.joined(separator: ", "))"
    }

    private func unsupportedConformanceAlternative(_ names: [String]) -> String {
        if names.contains("InsettableShape") {
            return "conform to Shape and inset the rect yourself in path(in:)"
        }
        if names.contains("Shape") {
            return "declare struct Name: Shape with stored values and one func path(in rect: CGRect) -> Path, apart from any View"
        }
        if names.contains(where: { ["Codable", "Decodable", "Encodable"].contains($0) }) {
            return networkingAlternative
        }
        return "use View, ViewModifier, LabelStyle, ButtonStyle, Identifiable, Equatable, Hashable, Comparable, CaseIterable, Error, LocalizedError, or a String or Int raw type"
    }

    func registerEnumConformances(_ conformances: DeclaredConformances, of enumeration: EnumDecl, modifiers: DeclModifierListSyntax, at position: Int32) {
        let identifier = ObjectIdentifier(enumeration)
        if let rawType = conformances.rawType {
            enumRawTypes[identifier] = rawType
        }
        if conformances.firstIsUnsupported || conformances.misplacedRawType != nil {
            enumsWithUnreadRawType.insert(identifier)
        }
        enumDeclarations[identifier] = EnumDeclaration(position: position, access: topLevelAccessRank(modifiers))
        registerErrorConformance(conformances, of: .enumeration(enumeration))
        if conformances.decodable {
            registerDecodableEnum(enumeration, at: conformances.decodablePosition ?? position)
        } else if conformances.codingKey {
            registerCodingKeyEnum(enumeration, at: conformances.decodablePosition ?? position)
        }
        if conformances.encodable {
            registerEncodableEnum(enumeration, at: conformances.encodablePosition ?? position)
        }
        if conformances.codingKey {
            codingKeyEnums.insert(identifier)
        }
        if conformances.caseIterable {
            caseIterableEnums[identifier] = conformances.position(of: "CaseIterable") ?? position
        }
        if conformances.identifiable {
            identifiableEnums[identifier] = conformances.position(of: "Identifiable") ?? position
            identifiableAccess[identifier] = topLevelAccessRank(modifiers)
        }
        if conformances.equatable || conformances.hashable || conformances.comparable {
            equatableDeclarations[identifier] = EquatableDeclaration(position: conformances.equatablePosition ?? position, requiresHashable: conformances.hashable)
        }
        if conformances.comparable {
            comparableDeclarations[identifier] = conformances.position(of: "Comparable") ?? position
        }
    }

    private func registerErrorConformance(_ conformances: DeclaredConformances, of type: TypeRef) {
        guard conformances.error, let identity = nominalIdentity(type) else { return }
        registerErrorType(type)
        if conformances.localizedError {
            localizedErrorTypes.insert(identity)
        }
    }

    func registerStructConformances(_ conformances: DeclaredConformances, of structure: StructDecl, at position: Int32) {
        registerErrorConformance(conformances, of: .structure(structure))
        if conformances.decodable {
            registerDecodableStruct(structure, at: conformances.decodablePosition ?? position)
        }
        if conformances.encodable {
            registerEncodableStruct(structure, at: conformances.encodablePosition ?? position)
        }
        if conformances.equatable || conformances.hashable || conformances.comparable {
            equatableDeclarations[ObjectIdentifier(structure)] = EquatableDeclaration(position: conformances.equatablePosition ?? position, requiresHashable: conformances.hashable)
        }
        if conformances.comparable {
            comparableDeclarations[ObjectIdentifier(structure)] = conformances.position(of: "Comparable") ?? position
        }
    }

    func synthesizeCaseFunctions(of enumeration: EnumDecl) {
        guard !enumeration.hasPayloads else { return }
        let identifier = ObjectIdentifier(enumeration)
        let position = enumDeclarations[identifier]?.position ?? 0
        if !enumeration.cases.isEmpty {
            let indexes = enumeration.cases.map { Expr(.integerLiteral($0.index, Double($0.index)), type: .int, position: position) }
            caseIndexFunctions[identifier] = caseSwitchFunction(named: "caseIndex", of: enumeration, result: .int, values: indexes)
        }
        guard caseIterableEnums[identifier] != nil else { return }
        let type = TypeRef.enumeration(enumeration)
        let values = enumeration.cases.map { Expr(.enumCase(enumeration, $0.index, []), type: type, position: position) }
        let function = FunctionDecl(name: "allCases", position: position)
        function.result = .array(type)
        function.body = [.returnValue(Expr(.arrayLiteral(values), type: .array(type), position: position), position: position)]
        allFunctions.append(function)
        allCasesFunctions[identifier] = function
    }

    func synthesizeRawValues(of enumeration: EnumDecl, from elements: [(EnumCaseElementSyntax, EnumCaseDecl)]) {
        guard let rawType = enumRawTypes[ObjectIdentifier(enumeration)] else {
            if enumsWithUnreadRawType.contains(ObjectIdentifier(enumeration)) {
                registerPoisonedRawValue(of: enumeration)
                return
            }
            for (element, _) in elements where element.rawValue != nil {
                report(.typeMismatch, at: position(of: element), item: "enum case \(element.name.text) has a raw value but \(enumeration.name) has no raw type")
            }
            return
        }
        var values: [Expr] = []
        var seen: Set<RawValue> = []
        var nextInteger: Int? = 0
        for (element, enumCase) in elements {
            let at = position(of: element)
            if !enumCase.payload.isEmpty {
                report(.typeMismatch, at: at, item: "enum with raw type cannot have cases with arguments")
                registerPoisonedRawValue(of: enumeration)
                return
            }
            guard let value = rawValue(of: element, type: rawType, next: nextInteger, at: at) else {
                registerPlaceholderRawValues(of: enumeration, type: rawType)
                return
            }
            guard seen.insert(value).inserted else {
                report(.typeMismatch, at: at, item: "raw value for enum case \(element.name.text) is not unique")
                registerPlaceholderRawValues(of: enumeration, type: rawType)
                return
            }
            switch value {
            case .integer(let number):
                nextInteger = number == Int.max ? nil : number + 1
                values.append(Expr(.integerLiteral(number, Double(number)), type: .int, position: at))
            case .string(let string):
                values.append(Expr(.stringLiteral(string), type: .string, position: at))
            }
        }
        let getter = caseSwitchFunction(named: "rawValue", of: enumeration, result: rawType, values: values)
        synthesizedRawValues.insert(ObjectIdentifier(getter))
        members[ObjectIdentifier(enumeration)]?.computed["rawValue"] = getter
        synthesizedRawInitializers[ObjectIdentifier(enumeration)] = rawValueInitializer(of: enumeration, rawType: rawType, values: values)
    }

    private func rawValueInitializer(of enumeration: EnumDecl, rawType: TypeRef, values: [Expr]) -> FunctionDecl {
        let position = values.first?.position ?? 0
        let function = FunctionDecl(name: "init(rawValue:)", position: position)
        let rawValue = Variable(name: "rawValue", isMutable: false, type: rawType, owner: function)
        let result = TypeRef.optional(.enumeration(enumeration))
        function.parameters = [Parameter(label: "rawValue", variable: rawValue, defaultValue: nil)]
        function.result = result
        let subject = Expr(.variable(rawValue), type: rawType, position: position)
        var cases = zip(enumeration.cases, values).map { enumCase, value in
            let found = Expr(.optionalWrap(Expr(.enumCase(enumeration, enumCase.index, []), type: .enumeration(enumeration), position: position)), type: result, position: position)
            return SwitchCase(patterns: [.value(value)], guardCondition: nil, body: [.returnValue(found, position: position)])
        }
        cases.append(SwitchCase(patterns: [.wildcard], guardCondition: nil, body: [.returnValue(Expr(.nilLiteral, type: result, position: position), position: position)]))
        function.body = [.switchOver(subject, cases, target: JumpTarget())]
        allFunctions.append(function)
        return function
    }

    private func registerPoisonedRawValue(of enumeration: EnumDecl) {
        let getter = FunctionDecl(name: "rawValue", position: 0)
        getter.result = solver.freshPoison()
        getter.selfVariable = Variable(name: "self", isMutable: false, type: .enumeration(enumeration), owner: getter)
        synthesizedRawValues.insert(ObjectIdentifier(getter))
        members[ObjectIdentifier(enumeration)]?.computed["rawValue"] = getter
    }

    private func registerPlaceholderRawValues(of enumeration: EnumDecl, type: TypeRef) {
        let placeholder = Expr(type == .string ? .stringLiteral("") : .integerLiteral(0, 0), type: type, position: 0)
        let values = enumeration.cases.map { _ in placeholder }
        let getter = caseSwitchFunction(named: "rawValue", of: enumeration, result: type, values: values)
        synthesizedRawValues.insert(ObjectIdentifier(getter))
        members[ObjectIdentifier(enumeration)]?.computed["rawValue"] = getter
    }

    func rawValue(of element: EnumCaseElementSyntax, type: TypeRef, next: Int?, at: Int32) -> RawValue? {
        guard let syntax = element.rawValue?.value else {
            if type == .string { return .string(unbacktickedCaseName(element.name.text)) }
            guard let next else {
                report(.typeMismatch, at: at, item: "implicit raw value of enum case \(element.name.text) overflows Int")
                return nil
            }
            return .integer(next)
        }
        let reported = diagnostics.count
        guard isRawValueLiteral(syntax), let literal = try? expression(syntax, expected: type) else {
            if diagnostics.count == reported {
                report(.typeMismatch, at: position(of: syntax), item: "raw value \(text(of: syntax)) must be \(type == .int ? "an Int" : "a String") literal")
            }
            return nil
        }
        switch (literal.kind, type) {
        case (.stringLiteral(let string), .string):
            return .string(string)
        case (.integerLiteral(let number?, _), .int):
            return .integer(number)
        case (.integerLiteral(nil, _), .int):
            report(.typeMismatch, at: position(of: syntax), item: "raw value \(text(of: syntax)) overflows Int")
            return nil
        default:
            report(.typeMismatch, at: position(of: syntax), item: "raw value \(text(of: syntax)) must be \(type == .int ? "an Int" : "a String") literal")
            return nil
        }
    }

    private func isRawValueLiteral(_ syntax: ExprSyntax) -> Bool {
        if let string = syntax.as(StringLiteralExprSyntax.self) {
            return !string.segments.contains { $0.is(ExpressionSegmentSyntax.self) }
        }
        if let prefix = syntax.as(PrefixOperatorExprSyntax.self), prefix.operator.text == "-" {
            return prefix.expression.is(IntegerLiteralExprSyntax.self)
        }
        return syntax.is(IntegerLiteralExprSyntax.self)
    }


    func caseSwitchFunction(named name: String, of enumeration: EnumDecl, result: TypeRef, values: [Expr]) -> FunctionDecl {
        let function = FunctionDecl(name: name, position: values.first?.position ?? 0)
        function.result = result
        let selfVariable = Variable(name: "self", isMutable: false, type: .enumeration(enumeration), owner: function)
        function.selfVariable = selfVariable
        let subject = Expr(.variable(selfVariable), type: .enumeration(enumeration), position: function.position)
        let cases = zip(enumeration.cases, values).map { enumCase, value in
            SwitchCase(patterns: [.enumCase(enumCase.index, [])], guardCondition: nil, body: [.returnValue(value, position: value.position)])
        }
        function.body = [.switchOver(subject, Array(cases), target: JumpTarget())]
        allFunctions.append(function)
        return function
    }

    func caseIndex(of value: Expr, in enumeration: EnumDecl) -> Expr? {
        guard let function = caseIndexFunctions[ObjectIdentifier(enumeration)] else { return nil }
        return Expr(.call(function, [value]), type: .int, position: value.position)
    }

    func allCases(of enumeration: EnumDecl, at: Int32) throws -> Expr? {
        guard let function = allCasesFunctions[ObjectIdentifier(enumeration)] else {
            if caseIterableEnums[ObjectIdentifier(enumeration)] != nil { throw ResolveAbort() }
            return nil
        }
        return Expr(.call(function, []), type: function.result, position: at)
    }

    func checkEnumConformances() {
        for enumeration in allEnums {
            let identifier = ObjectIdentifier(enumeration)
            if let at = caseIterableEnums[identifier], enumeration.hasPayloads {
                report(.typeMismatch, at: at, item: "type '\(enumeration.name)' does not conform to protocol 'CaseIterable'", alternative: "remove the cases' payloads")
            }
            if let at = identifiableEnums[identifier] {
                checkIdentifiableEnum(enumeration, at: at)
            }
            checkDeclaredRawValue(of: enumeration)
            if enumRawTypes[identifier] != nil, enumeration.cases.isEmpty, let declaration = enumDeclarations[identifier] {
                report(.typeMismatch, at: declaration.position, item: "an enum with no cases cannot declare a raw type")
            }
        }
    }

    private func checkDeclaredRawValue(of enumeration: EnumDecl) {
        let identifier = ObjectIdentifier(enumeration)
        guard let rawType = enumRawTypes[identifier], let getter = members[identifier]?.computed["rawValue"],
              !synthesizedRawValues.contains(ObjectIdentifier(getter)), !solver.isPoisoned(getter.result) else {
            return
        }
        if solver.shallow(getter.result) != rawType {
            report(
                .unsupportedSyntax,
                at: getter.position,
                item: "rawValue of type \(solver.describe(getter.result)) beside the raw type \(solver.describe(rawType))",
                alternative: "declare rawValue as \(solver.describe(rawType)), or give the property another name"
            )
            return
        }
        let required = enumDeclarations[identifier]?.access ?? .internal
        if getterAccessRank(getter) < required {
            report(.typeMismatch, at: getter.position, item: "property 'rawValue' must be declared \(required) to satisfy 'RawRepresentable'")
        }
    }

    private func checkIdentifiableEnum(_ enumeration: EnumDecl, at: Int32) {
        let identifier = ObjectIdentifier(enumeration)
        guard let getter = members[identifier]?.computed["id"] else {
            report(.typeMismatch, at: at, item: "type '\(enumeration.name)' does not conform to protocol 'Identifiable'", alternative: "add var id: String { rawValue }")
            return
        }
        let required = identifiableAccess[identifier] ?? .internal
        if getterAccessRank(getter) < required {
            report(.typeMismatch, at: at, item: "property 'id' must be declared \(required) to satisfy 'Identifiable'")
        }
        reportUnsupportedIdentity(getter.result, of: enumeration.name, at: at)
    }

    func getterAccessRank(_ getter: FunctionDecl) -> AccessRank {
        computedAccess[ObjectIdentifier(getter)] ?? .internal
    }

    func checkEquatableConformances() {
        for structure in allStructs {
            guard let declaration = equatableDeclarations[ObjectIdentifier(structure)],
                  declaration.requiresHashable || customOperator("==", on: .structure(structure)) == nil else { continue }
            for field in structure.fields where !isEquatableStorage(field.type, hashable: declaration.requiresHashable) || field.isStateBox {
                reportEquatableFailure(structure.name, field: field.name, declaration)
            }
        }
        for enumeration in allEnums {
            guard let declaration = equatableDeclarations[ObjectIdentifier(enumeration)],
                  declaration.requiresHashable || customOperator("==", on: .enumeration(enumeration)) == nil else { continue }
            for enumCase in enumeration.cases {
                for field in enumCase.payload where !isEquatableStorage(field.type, hashable: declaration.requiresHashable) {
                    reportEquatableFailure(enumeration.name, field: enumCase.name, declaration)
                }
            }
        }
    }

    private func reportEquatableFailure(_ typeName: String, field: String, _ declaration: EquatableDeclaration) {
        let protocolName = declaration.requiresHashable ? "Hashable" : "Equatable"
        report(.typeMismatch, at: declaration.position, item: "type '\(typeName)' does not conform to protocol '\(protocolName)' because of \(field)")
    }

    func isEquatableStorage(_ type: TypeRef, hashable: Bool) -> Bool {
        if solver.isPoisoned(type) { return true }
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .character, .substring, .uuid, .date:
            return true
        case .swiftUIValue(let name):
            return hashableSwiftUIValues.contains(name)
        case .array(let element), .optional(let element):
            return isEquatableStorage(element, hashable: hashable)
        case .sequence(.dictionary, _):
            guard let parts = dictionaryParts(type) else { return false }
            return isEquatableStorage(parts.value, hashable: hashable)
        case .enumeration(let enumeration):
            if !enumeration.hasPayloads { return true }
            return declaresEquatable(ObjectIdentifier(enumeration), hashable: hashable)
        case .structure(let structure):
            return declaresEquatable(ObjectIdentifier(structure), hashable: hashable)
        default:
            return false
        }
    }

    private func declaresEquatable(_ identifier: ObjectIdentifier, hashable: Bool) -> Bool {
        guard let declaration = equatableDeclarations[identifier] else { return false }
        return declaration.requiresHashable || !hashable
    }
}
