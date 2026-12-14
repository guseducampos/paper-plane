import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let maximumTypeDepth = 32

extension Resolver {
    func resolveType(_ syntax: TypeSyntax) throws -> TypeRef {
        typeDepth += 1
        defer { typeDepth -= 1 }
        guard typeDepth <= maximumTypeDepth else {
            throw failure(.unsupportedType, at: position(of: syntax), item: "type is nested too deeply")
        }
        return try resolveTypeSyntax(syntax)
    }

    private func resolveTypeSyntax(_ syntax: TypeSyntax) throws -> TypeRef {
        switch syntax.as(TypeSyntaxEnum.self) {
        case .identifierType(let node):
            return try resolveNamedType(node)
        case .memberType(let node):
            return try resolveMemberType(node)
        case .arrayType(let node):
            return .array(try resolveType(node.element))
        case .dictionaryType(let node):
            return try dictionaryTypeSyntax(node)
        case .optionalType(let node):
            return .optional(try resolveType(node.wrappedType))
        case .functionType(let node):
            if let effects = node.effectSpecifiers, effects.asyncSpecifier != nil || effects.throwsClause != nil {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "effect specifier \(text(of: effects))")
            }
            if let inoutType = try inoutFunctionType(node) {
                return inoutType
            }
            let parameters = try node.parameters.map { try resolveType($0.type) }
            let result = try resolveType(node.returnClause.type)
            try erasedFunctionType(parameters: parameters, result: result, at: position(of: node))
            return .function(parameters: parameters, result: result)
        case .attributedType(let node):
            let isEscaping = node.attributes.count == 1 && text(of: node.attributes) == "@escaping" && node.specifiers.isEmpty
            guard isEscaping else {
                throw failure(.unsupportedSyntax, at: position(of: node), item: "type attribute \(text(of: node))")
            }
            return try resolveType(node.baseType)
        case .someOrAnyType(let node) where node.someOrAnySpecifier.tokenKind == .keyword(.some) && text(of: node.constraint) == "View" && importsSwiftUI && isOpenedViewPosition(syntax):
            return openSomeView()
        case .someOrAnyType(let node) where node.someOrAnySpecifier.tokenKind == .keyword(.any) && text(of: node.constraint) == "Error":
            return anyErrorType
        case .someOrAnyType(let node) where visibleProgramProtocol(text(of: node.constraint)) != nil && nominalType(named: text(of: node.constraint)) == nil:
            let keyword: Keyword? = if case .keyword(let value) = node.someOrAnySpecifier.tokenKind { value } else { nil }
            return try protocolTypeReference(text(of: node.constraint), specifier: keyword, at: position(of: node)) ?? anyErrorType
        case .tupleType(let node):
            if node.elements.count == 1, let element = node.elements.first, element.firstName == nil {
                return try resolveType(element.type)
            }
            if node.elements.isEmpty {
                return .void
            }
            return try labeledTupleType(node)
        default:
            throw failure(.unsupportedType, at: position(of: syntax), item: "type \(text(of: syntax))")
        }
    }

    private func resolveNamedType(_ node: IdentifierTypeSyntax) throws -> TypeRef {
        let name = node.name.text
        let at = position(of: node)
        if let handle = try taskHandleType(node) {
            return handle
        }
        if node.genericArgumentClause == nil, let substituted = substitutedGenericParameter(name) {
            try requireErasablePosition(TypeSyntax(node), type: substituted)
            return substituted
        }
        if let clause = node.genericArgumentClause, visibleGenericDeclaration(name) != nil {
            return try specializedType(name, clause, at: at)
        }
        if node.genericArgumentClause == nil, visibleGenericDeclaration(name) != nil {
            throw missingTypeArguments(name, at: at)
        }
        if let arguments = node.genericArgumentClause?.arguments {
            let types = try arguments.map { argument -> TypeRef in
                guard case .type(let type) = argument.argument else {
                    throw failure(.unsupportedType, at: at, item: "generic argument \(text(of: argument))")
                }
                return try resolveType(type)
            }
            if name == "Array", types.count == 1 { return .array(types[0]) }
            if isDictionaryName(name), types.count == 2 {
                requireHashableKey(types[0], owner: "Dictionary key", at: at)
                return dictionaryType(key: types[0], value: types[1])
            }
            if isSetName(name), types.count == 1 {
                requireHashableKey(types[0], owner: "Set element", at: at)
                return setType(of: types[0])
            }
            if name == "Optional", types.count == 1 { return .optional(types[0]) }
            if importsSwiftUI, name == "Binding", nominalType(named: name) == nil {
                throw failure(.unsupportedType, at: at, item: "type \(text(of: node))", alternative: bindingTypeAlternative)
            }
            throw failure(.unsupportedType, at: at, item: "type \(text(of: node))")
        }
        switch name {
        case "Int": return .int
        case "Double": return .double
        case "Bool": return .bool
        case "String": return .string
        case "Character": return .character
        case "Substring": return .substring
        case "Void": return .void
        case "Error": return anyErrorType
        default: break
        }
        if let type = nominalType(named: name) {
            if case .structure(let structure) = type { try rejectBareErasedStruct(name, structure, at: at) }
            return type
        }
        try rejectCapabilityNamespaceAsType(name, at: at)
        if let existential = try protocolTypeReference(name, specifier: nil, at: at) {
            return existential
        }
        if let configuration = styleConfigurationTypeNamed(name) { return configuration }
        if name == "Content", isInsideViewModifier { return .view }
        if name == "CGFloat", importsSwiftUI {
            guard typeDepth == 1 else {
                throw failure(.unsupportedType, at: at, item: "CGFloat inside another type", alternative: "write Double there; Swift converts a CGFloat to and from Double only as a whole value")
            }
            return .double
        }
        if let type = foundationDateType(named: name) { return type }
        if let type = geometryType(named: name) { return type }
        if isPathName(name) { return pathType }
        if let type = foundationJSONType(named: name) { return type }
        if let type = foundationNetworkType(named: name) { return type }
        if name == "Self" {
            guard let owner = currentTypeContext() else {
                throw failure(.unknownName, at: at, item: name, alternative: "use Self only inside a struct or enum")
            }
            return owner
        }
        if isIndexSetName(name) {
            return indexSetType
        }
        if isSetName(name) {
            let element = solver.fresh()
            requireHashableKey(element, owner: "Set element", at: at)
            deferredChecks.append(.inferred(setType(of: element), item: "Set", position: at))
            return setType(of: element)
        }
        if name == uuidTypeName {
            guard importsSwiftUI else {
                throw failure(.unknownName, at: at, item: name, alternative: uuidImportAlternative)
            }
            return .uuid
        }
        if importsSwiftUI, firstClassValueTypes.contains(name) || localizedValueTypes.contains(name) || name == textValueType { return .swiftUIValue(name) }
        if knownUnsupportedTypes.contains(name) || (importsSwiftUI && swiftUIViewNames.contains(name))
            || (importsCharts && chartsTypeNames.contains(name)) || isCapabilityViewName(name) {
            throw failure(.unsupportedType, at: at, item: "type \(name)", alternative: unsupportedTypeAlternative(name))
        }
        throw failure(.unknownName, at: at, item: name, alternative: unknownNameAlternative(name))
    }
}

let uuidTypeName = "UUID"
let uuidImportAlternative = "import SwiftUI, which brings Foundation's UUID"

let knownUnsupportedTypes: Set<String> = [
    "Float", "Float16", "Float32", "Float64", "CGFloat", "UnicodeScalar",
    "Int8", "Int16", "Int32", "Int64", "UInt", "UInt8", "UInt16", "UInt32", "UInt64",
    "Range", "ClosedRange", "Any", "AnyObject", "Never", "AsyncStream", "AsyncThrowingStream",
    "NumberFormatter", "DateFormatter", "ISO8601DateFormatter", "DateComponentsFormatter", "DateIntervalFormatter", "Formatter",
    "Measurement", "Locale", "DateInterval", "NSString", "NSNumber", "NSAttributedString", "MeasurementFormatter",
    "ByteCountFormatter", "PersonNameComponentsFormatter", "ListFormatter", "RelativeDateTimeFormatter",
    "NSDictionary", "NSMutableDictionary", "NSSet", "NSMutableSet", "NSArray", "NSMutableArray", "Decimal", "PersonNameComponents",
]

let foundationCollectionTypes: Set<String> = ["NSDictionary", "NSMutableDictionary", "NSSet", "NSMutableSet", "NSArray", "NSMutableArray"]

func unsupportedTypeAlternative(_ name: String) -> String? {
    switch name {
    case "UnicodeScalar": "use Character, and its members such as isLetter or isASCII"
    case "AsyncStream", "AsyncThrowingStream": concurrencyAlternative
    case "Range", "ClosedRange": "let the range's type be inferred, as in let hours = 0..<24"
    case "DateFormatter", "ISO8601DateFormatter", "DateComponentsFormatter", "DateIntervalFormatter":
        "use date.formatted(...), as in date.formatted(date: .abbreviated, time: .shortened) or date.formatted(.iso8601)"
    case "Measurement": "keep the number in a Double and format it with formatted()"
    case "Decimal": "keep the amount in a Double, or in an Int of cents, and format it with formatted(.currency(code:))"
    case "PersonNameComponents": "keep the name's parts in Strings and join them"
    case "Locale": "format with the host's locale, which formatted() uses"
    case "DateInterval": "keep the start and end as two Dates"
    case "NumberFormatter", "Formatter", "NSString", "NSNumber", "NSAttributedString", "MeasurementFormatter",
         "ByteCountFormatter", "PersonNameComponentsFormatter", "ListFormatter", "RelativeDateTimeFormatter":
        "use value.formatted(...) or String(format:)"
    case _ where foundationCollectionTypes.contains(name): "use Swift's Dictionary, Set or Array"
    default: nil
    }
}
