import EngineDiagnostics
import EngineIR
import SwiftSyntax

let maximumStoredSettings = 32
let maximumStoredSettingKeyLength = 128
private let appStorageWrapper = "AppStorage"
private let appStorageAlternative = "write @AppStorage(\"key\") private var name = false, with a string literal key and a literal default"
private let settingTypesAlternative = "store a Bool, Int, Double, String, or an enum with String or Int raw values"

struct StoredSettingDeclaration {
    let index: Int
    let typeName: String
    let defaultText: String
    let position: Int32
}

private enum StoredSettingKindCode: Int {
    case bool
    case int
    case double
    case string
    case enumeration
}

extension Resolver {
    func isAppStorageDeclaration(_ node: VariableDeclSyntax) -> Bool {
        guard importsSwiftUI, node.attributes.count == 1, case .attribute(let attribute) = node.attributes.first else { return false }
        return text(of: attribute.attributeName) == appStorageWrapper && nominalType(named: appStorageWrapper) == nil
    }

    func resolveAppStorageProperty(_ node: VariableDeclSyntax, in structure: StructDecl) {
        let at = position(of: node)
        guard viewStructs[ObjectIdentifier(structure)] != nil else {
            report(.unsupportedSyntax, at: at, item: "@AppStorage outside a view", alternative: "declare it in a View")
            return
        }
        guard let key = storedSettingKey(node, at: at) else { return }
        guard node.bindingSpecifier.tokenKind == .keyword(.var), node.bindings.count == 1, let binding = node.bindings.first,
              binding.accessorBlock == nil, let identifier = binding.pattern.as(IdentifierPatternSyntax.self) else {
            report(.unsupportedSyntax, at: at, item: "@AppStorage needs a single var", alternative: appStorageAlternative)
            return
        }
        guard let initializer = binding.initializer?.value, isLiteralSettingDefault(initializer) else {
            report(.unsupportedSyntax, at: at, item: "@AppStorage without a literal default", alternative: appStorageAlternative)
            return
        }
        var type: TypeRef = solver.fresh()
        if let annotation = binding.typeAnnotation?.type {
            type = (try? resolveType(annotation)) ?? solver.freshPoison()
        }
        let name = identifier.identifier.text
        if structure.fields.contains(where: { $0.name == name || $0.name == "_\(name)" || "_\($0.name)" == name }) {
            report(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
            return
        }
        let field = StructField(name: name, isMutable: false, type: .stateBox(type), hasDefault: true)
        field.isStateBox = true
        field.storedSettingKey = key
        field.isPrivate = node.modifiers.contains { $0.name.text == "private" }
        structure.fields.append(field)
        fieldPositions[ObjectIdentifier(field)] = at
        pendingFieldDefaults.append(PendingFieldDefault(owner: structure, field: field, value: initializer, isAnnotated: binding.typeAnnotation != nil))
    }

    private func storedSettingKey(_ node: VariableDeclSyntax, at: Int32) -> String? {
        guard case .attribute(let attribute) = node.attributes.first, case .argumentList(let arguments)? = attribute.arguments,
              arguments.count == 1, let argument = arguments.first, argument.label == nil,
              let literal = argument.expression.as(StringLiteralExprSyntax.self),
              literal.segments.allSatisfy({ $0.is(StringSegmentSyntax.self) }) else {
            report(.unsupportedSyntax, at: at, item: "attribute \(text(of: node.attributes))", alternative: appStorageAlternative)
            return nil
        }
        let key = literal.segments.compactMap { $0.as(StringSegmentSyntax.self)?.content.text }.joined()
        guard !key.isEmpty, key.count <= maximumStoredSettingKeyLength else {
            report(.unsupportedSyntax, at: at, item: "@AppStorage key of \(key.count) characters", alternative: "use a key of 1 to \(maximumStoredSettingKeyLength) characters")
            return nil
        }
        return key
    }

    private func isLiteralSettingDefault(_ syntax: ExprSyntax) -> Bool {
        if syntax.is(BooleanLiteralExprSyntax.self) || syntax.is(IntegerLiteralExprSyntax.self) || syntax.is(FloatLiteralExprSyntax.self) {
            return true
        }
        if let prefix = syntax.as(PrefixOperatorExprSyntax.self), prefix.operator.text == "-" {
            return prefix.expression.is(IntegerLiteralExprSyntax.self) || prefix.expression.is(FloatLiteralExprSyntax.self)
        }
        if let literal = syntax.as(StringLiteralExprSyntax.self) {
            return literal.segments.allSatisfy { $0.is(StringSegmentSyntax.self) }
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil {
            return member.base == nil || member.base?.is(DeclReferenceExprSyntax.self) == true
        }
        return false
    }

    func finishStoredSetting(_ field: StructField, defaultValue: Expr, syntax: ExprSyntax) {
        guard let key = field.storedSettingKey, case .stateBox(let declared) = field.type else { return }
        let at = position(of: syntax)
        let type = solver.shallow(declared)
        guard let (kind, caseCount) = storedSettingKind(of: type) else {
            report(.unsupportedType, at: at, item: "@AppStorage of type \(solver.describe(type))", alternative: settingTypesAlternative)
            return
        }
        let typeName = solver.describe(type)
        let defaultText = text(of: syntax)
        let index: Int
        if let existing = storedSettings[key] {
            guard existing.typeName == typeName, existing.defaultText == defaultText else {
                report(
                    .unsupportedSyntax,
                    at: at,
                    item: "@AppStorage(\"\(key)\") declared again with another type or default",
                    alternative: "give every @AppStorage(\"\(key)\") the type \(existing.typeName) and the default \(existing.defaultText)"
                )
                return
            }
            index = existing.index
        } else {
            guard storedSettings.count < maximumStoredSettings else {
                report(.unsupportedSyntax, at: at, item: "more than \(maximumStoredSettings) @AppStorage keys", alternative: "keep related values in fewer keys")
                return
            }
            index = storedSettings.count
            storedSettings[key] = StoredSettingDeclaration(index: index, typeName: typeName, defaultText: defaultText, position: at)
        }
        let arguments = [
            Expr(.integerLiteral(index, Double(index)), type: .int, position: at),
            Expr(.integerLiteral(kind.rawValue, Double(kind.rawValue)), type: .int, position: at),
            Expr(.stringLiteral(key), type: .string, position: at),
            Expr(.integerLiteral(caseCount, Double(caseCount)), type: .int, position: at),
            defaultValue,
        ]
        field.defaultValue = library(.settingBox, arguments, field.type, at: at)
    }

    private func storedSettingKind(of type: TypeRef) -> (StoredSettingKindCode, Int)? {
        switch type {
        case .bool: return (.bool, 0)
        case .int: return (.int, 0)
        case .double: return (.double, 0)
        case .string: return (.string, 0)
        case .enumeration(let enumeration):
            guard !enumeration.hasPayloads, let raw = enumRawTypes[ObjectIdentifier(enumeration)], raw == .int || raw == .string else { return nil }
            return (.enumeration, enumeration.cases.count)
        default:
            return nil
        }
    }
}
