import EngineDiagnostics
import EngineIR
import SwiftSyntax

struct DeclaredConformances {
    var view = false
    var identifiable = false
    var equatable = false
    var hashable = false
    var caseIterable = false
    var rawType: TypeRef?
    var unsupported: [String] = []
    var misplacedRawType: String?
    var firstIsUnsupported = false
}

struct EquatableDeclaration {
    let position: Int32
    let requiresHashable: Bool
}

extension Resolver {
    func declaredConformances(_ inheritance: InheritanceClauseSyntax?, declaredTypes: Set<String>, isEnum: Bool) -> DeclaredConformances {
        var found = DeclaredConformances()
        for (index, inherited) in (inheritance?.inheritedTypes ?? []).enumerated() {
            let name = text(of: inherited.type)
            guard !declaredTypes.contains(name) else {
                found.unsupported.append(name)
                continue
            }
            switch name {
            case "View" where importsSwiftUI && !isEnum: found.view = true
            case "Identifiable": found.identifiable = true
            case "Equatable": found.equatable = true
            case "Hashable": found.hashable = true
            case "CaseIterable" where isEnum: found.caseIterable = true
            case "String" where isEnum && index == 0: found.rawType = .string
            case "Int" where isEnum && index == 0: found.rawType = .int
            case "String" where isEnum, "Int" where isEnum: found.misplacedRawType = name
            default:
                found.unsupported.append(name)
                found.firstIsUnsupported = found.firstIsUnsupported || index == 0
            }
        }
        return found
    }

    func reportUnsupportedConformances(_ conformances: DeclaredConformances, at position: Int32) {
        if let name = conformances.misplacedRawType {
            report(.typeMismatch, at: position, item: "raw type '\(name)' must appear first in the enum inheritance clause")
        }
        guard !conformances.unsupported.isEmpty else { return }
        report(
            .unsupportedSyntax,
            at: position,
            item: "conformance to \(conformances.unsupported.joined(separator: ", "))",
            alternative: "use View, Identifiable, Equatable, Hashable, CaseIterable, or a String or Int raw type"
        )
    }

    func registerEnumConformances(_ conformances: DeclaredConformances, of enumeration: EnumDecl, modifiers: DeclModifierListSyntax, at position: Int32) {
        let identifier = ObjectIdentifier(enumeration)
        if let rawType = conformances.rawType {
            enumRawTypes[identifier] = rawType
        }
        if conformances.firstIsUnsupported || conformances.misplacedRawType != nil {
            enumsWithUnreadRawType.insert(identifier)
        }
        if conformances.caseIterable {
            caseIterableEnums[identifier] = position
        }
        if conformances.identifiable {
            identifiableEnums[identifier] = position
            identifiableAccess[identifier] = topLevelAccessRank(modifiers)
        }
        if conformances.equatable || conformances.hashable {
            equatableDeclarations[identifier] = EquatableDeclaration(position: position, requiresHashable: conformances.hashable)
        }
    }

    func registerStructConformances(_ conformances: DeclaredConformances, of structure: StructDecl, at position: Int32) {
        if conformances.equatable || conformances.hashable {
            equatableDeclarations[ObjectIdentifier(structure)] = EquatableDeclaration(position: position, requiresHashable: conformances.hashable)
        }
    }

    func synthesizeRawValues(of enumeration: EnumDecl, from elements: [(EnumCaseElementSyntax, EnumCaseDecl)]) {
        guard let rawType = enumRawTypes[ObjectIdentifier(enumeration)] else {
            if enumsWithUnreadRawType.contains(ObjectIdentifier(enumeration)) { return }
            for (element, _) in elements where element.rawValue != nil {
                report(.typeMismatch, at: position(of: element), item: "enum case \(element.name.text) has a raw value but \(enumeration.name) has no raw type")
            }
            return
        }
        var values: [Expr] = []
        var seen: Set<String> = []
        var nextInteger = 0
        for (element, enumCase) in elements {
            let at = position(of: element)
            if !enumCase.payload.isEmpty {
                report(.typeMismatch, at: at, item: "enum with raw type cannot have cases with arguments")
                return
            }
            guard let value = rawValue(of: element, type: rawType, next: nextInteger, at: at) else { return }
            switch value.kind {
            case .integerLiteral(let number?, _):
                nextInteger = number &+ 1
                if !seen.insert(String(number)).inserted {
                    report(.typeMismatch, at: at, item: "raw value for enum case \(element.name.text) is not unique")
                    return
                }
            case .stringLiteral(let string):
                if !seen.insert(string).inserted {
                    report(.typeMismatch, at: at, item: "raw value for enum case \(element.name.text) is not unique")
                    return
                }
            default:
                return
            }
            values.append(value)
        }
        let getter = caseSwitchFunction(named: "rawValue", of: enumeration, result: rawType, values: values)
        members[ObjectIdentifier(enumeration)]?.computed["rawValue"] = getter
    }

    private func rawValue(of element: EnumCaseElementSyntax, type: TypeRef, next: Int, at: Int32) -> Expr? {
        guard let syntax = element.rawValue?.value else {
            if type == .string {
                return Expr(.stringLiteral(unbacktickedName(element.name.text)), type: .string, position: at)
            }
            return Expr(.integerLiteral(next, Double(next)), type: .int, position: at)
        }
        let literal: Expr
        do {
            literal = try expression(syntax, expected: type)
        } catch {
            return nil
        }
        switch (literal.kind, type) {
        case (.stringLiteral, .string):
            return Expr(literal.kind, type: .string, position: at)
        case (.integerLiteral(let number?, _), .int):
            return Expr(.integerLiteral(number, Double(number)), type: .int, position: at)
        default:
            report(.typeMismatch, at: position(of: syntax), item: "raw value \(text(of: syntax)) must be a \(solver.describe(type)) literal")
            return nil
        }
    }

    private func unbacktickedName(_ name: String) -> String {
        name.count > 2 && name.hasPrefix("`") && name.hasSuffix("`") ? String(name.dropFirst().dropLast()) : name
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

    func caseIndex(of value: Expr, in enumeration: EnumDecl) -> Expr {
        let identifier = ObjectIdentifier(enumeration)
        let function = caseIndexFunctions[identifier] ?? {
            let indexes = enumeration.cases.map { Expr(.integerLiteral($0.index, Double($0.index)), type: .int, position: value.position) }
            let made = caseSwitchFunction(named: "caseIndex", of: enumeration, result: .int, values: indexes)
            caseIndexFunctions[identifier] = made
            return made
        }()
        return Expr(.call(function, [value]), type: .int, position: value.position)
    }

    func allCases(of enumeration: EnumDecl, at: Int32) throws -> Expr? {
        guard caseIterableEnums[ObjectIdentifier(enumeration)] != nil else { return nil }
        let type = TypeRef.enumeration(enumeration)
        let values = enumeration.cases.map { Expr(.enumCase(enumeration, $0.index, []), type: type, position: at) }
        return Expr(.arrayLiteral(values), type: .array(type), position: at)
    }

    func checkEnumConformances() {
        for enumeration in enums.values {
            let identifier = ObjectIdentifier(enumeration)
            if let at = caseIterableEnums[identifier], enumeration.hasPayloads {
                report(.typeMismatch, at: at, item: "type '\(enumeration.name)' does not conform to protocol 'CaseIterable'", alternative: "remove the cases' payloads")
            }
            if let at = identifiableEnums[identifier] {
                checkIdentifiableEnum(enumeration, at: at)
            }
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
        let type = solver.shallow(getter.result)
        if type != .int, type != .string, !solver.isPoisoned(getter.result) {
            report(.unsupportedType, at: at, item: "Identifiable id of type \(solver.describe(getter.result))", alternative: "use an Int or String id")
        }
    }

    private func getterAccessRank(_ getter: FunctionDecl) -> AccessRank {
        if getter.isPrivate { return .private }
        if getter.isBelowInternalAccess { return .fileprivate }
        return .internal
    }

    func checkEquatableConformances() {
        for structure in structs.values {
            guard let declaration = equatableDeclarations[ObjectIdentifier(structure)] else { continue }
            for field in structure.fields where !isEquatableStorage(field.type, hashable: declaration.requiresHashable) || field.isStateBox {
                reportEquatableFailure(structure.name, field: field.name, declaration)
            }
        }
        for enumeration in enums.values {
            guard let declaration = equatableDeclarations[ObjectIdentifier(enumeration)] else { continue }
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

    private func isEquatableStorage(_ type: TypeRef, hashable: Bool) -> Bool {
        if solver.isPoisoned(type) { return true }
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .swiftUIValue:
            return true
        case .array(let element), .optional(let element):
            return isEquatableStorage(element, hashable: hashable)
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
