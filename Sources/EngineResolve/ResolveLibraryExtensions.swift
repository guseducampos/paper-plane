import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let sharedLibraryMemberNames: Set<String> = [
    "init", "self", "description", "debugDescription", "customMirror", "hashValue", "hash", "formatted", "random",
    "min", "max", "advanced", "distance",
]

private let integerMemberNames: Set<String> = [
    "magnitude", "signum", "isMultiple", "quotientAndRemainder", "bitWidth", "leadingZeroBitCount", "trailingZeroBitCount",
    "nonzeroBitCount", "words", "byteSwapped", "littleEndian", "bigEndian", "zero", "isSigned", "addingReportingOverflow",
    "subtractingReportingOverflow", "multipliedReportingOverflow", "dividedReportingOverflow", "remainderReportingOverflow",
    "multipliedFullWidth", "dividingFullWidth", "negate", "bitPattern",
]

private let floatingPointMemberNames: Set<String> = [
    "magnitude", "sign", "rounded", "round", "squareRoot", "formSquareRoot", "addProduct", "addingProduct", "remainder",
    "formRemainder", "truncatingRemainder", "formTruncatingRemainder", "isEqual", "isLess", "isLessThanOrEqualTo",
    "isTotallyOrdered", "isNormal", "isFinite", "isZero", "isSubnormal", "isInfinite", "isNaN", "isSignalingNaN",
    "isCanonical", "exponent", "significand", "ulp", "nextUp", "nextDown", "binade", "significandWidth",
    "exponentBitPattern", "significandBitPattern", "bitPattern", "pi", "infinity", "nan", "signalingNaN",
    "greatestFiniteMagnitude", "leastNormalMagnitude", "leastNonzeroMagnitude", "ulpOfOne", "radix", "zero", "negate",
    "maximum", "minimum", "maximumMagnitude", "minimumMagnitude", "exponentBitCount", "significandBitCount",
]

private let stringMemberNames: Set<String> = [
    "count", "isEmpty", "first", "last", "startIndex", "endIndex", "indices", "uppercased", "lowercased", "capitalized",
    "hasPrefix", "hasSuffix", "contains", "split", "components", "replacingOccurrences", "trimmingCharacters", "prefix",
    "suffix", "dropFirst", "dropLast", "reversed", "sorted", "sort", "map", "filter", "reduce", "compactMap", "flatMap",
    "forEach", "enumerated", "append", "insert", "remove", "removeAll", "removeFirst", "removeLast", "popLast", "utf8",
    "utf16", "unicodeScalars", "utf8CString", "localizedCapitalized", "localizedLowercase", "localizedUppercase", "data",
    "range", "index", "firstIndex", "lastIndex", "allSatisfy", "joined", "padding", "applying", "folding", "write",
    "withCString", "lengthOfBytes", "cString", "starts", "elementsEqual", "firstRange", "ranges", "replacing",
    "trimmingPrefix", "wholeMatch", "prefixMatch", "matches", "formIndex", "randomElement", "shuffled", "lazy",
    "makeIterator", "underestimatedCount", "firstMatch", "localizedCompare", "compare", "caseInsensitiveCompare",
    "localizedCaseInsensitiveCompare", "localizedStandardCompare", "localizedStandardContains",
    "localizedCaseInsensitiveContains", "addingPercentEncoding", "removingPercentEncoding", "reserveCapacity",
    "replaceSubrange", "removeSubrange", "isContiguousUTF8", "makeContiguousUTF8", "precomposedStringWithCanonicalMapping",
    "decomposedStringWithCanonicalMapping", "drop", "subscript", "isASCII", "utf8Count", "characters",
]

let libraryProtocolNames: Set<String> = [
    "Equatable", "Hashable", "Comparable", "Identifiable", "CaseIterable", "Codable", "Decodable", "Encodable", "Error",
    "LocalizedError", "CustomStringConvertible", "CustomDebugStringConvertible", "Sequence", "Collection",
    "BidirectionalCollection", "RandomAccessCollection", "MutableCollection", "RangeReplaceableCollection", "Numeric",
    "AdditiveArithmetic", "BinaryInteger", "FixedWidthInteger", "SignedInteger", "UnsignedInteger", "SignedNumeric",
    "FloatingPoint", "BinaryFloatingPoint", "StringProtocol", "RawRepresentable", "Sendable", "Strideable",
    "ExpressibleByIntegerLiteral", "ExpressibleByStringLiteral", "CodingKey", "IteratorProtocol", "OptionSet", "SetAlgebra",
]

let globalNamesNoLibraryTypeDeclares: Set<String> = [
    "print", "debugPrint", "dump", "abs", "sqrt", "floor", "ceil", "pow", "sin", "cos", "tan", "log", "exp", "zip",
    "withAnimation", "type", "assert", "precondition", "fatalError",
]

private let boolMemberNames: Set<String> = ["toggle"]

private let dateMemberNames: Set<String> = [
    "timeIntervalSince1970", "timeIntervalSinceNow", "timeIntervalSinceReferenceDate", "timeIntervalSince",
    "addingTimeInterval", "addTimeInterval", "now", "distantPast", "distantFuture", "compare", "ISO8601Format",
]

private let colorMemberNames: Set<String> = [
    "gradient", "cgColor", "opacity", "resolve", "mix", "headroom", "exposureAdjust", "resolveHDR", "accentColor",
]

extension Resolver {
    func extendableLibraryType(named name: String) -> TypeRef? {
        switch name {
        case "Int": .int
        case "Double": .double
        case "String": .string
        case "Bool": .bool
        case dateTypeName where importsSwiftUI: .date
        case "Color" where importsSwiftUI: .swiftUIValue("Color")
        default: nil
        }
    }

    func isLibraryExtended(_ type: TypeRef) -> Bool {
        libraryExtensionMembers[solver.shallow(type)] != nil
    }

    func libraryMemberNames(of type: TypeRef) -> Set<String> {
        switch solver.shallow(type) {
        case .int: sharedLibraryMemberNames.union(integerMemberNames)
        case .double: sharedLibraryMemberNames.union(floatingPointMemberNames)
        case .string: sharedLibraryMemberNames.union(stringMemberNames)
        case .bool: sharedLibraryMemberNames.union(boolMemberNames)
        case .date: sharedLibraryMemberNames.union(dateMemberNames)
        case .swiftUIValue("Color"):
            sharedLibraryMemberNames.union(colorMemberNames).union(swiftUIValues["Color"] ?? []).union(swiftUIConcreteMethods["Color"] ?? [])
        default: []
        }
    }

    func declareLibraryExtension(_ node: ExtensionDeclSyntax, owner: TypeRef, name: String) {
        let at = position(of: node)
        if let inheritance = node.inheritanceClause {
            report(
                .unsupportedSyntax,
                at: at,
                item: "conformance \(text(of: inheritance)) added to \(name) in an extension",
                alternative: "wrap the value in a struct the program declares, as in struct Tagged: Identifiable { let value: \(name); var id: \(name) { value } }"
            )
        }
        if let whereClause = node.genericWhereClause {
            report(.unsupportedSyntax, at: at, item: "where clause \(text(of: whereClause)) on an extension of \(name)", alternative: "write a free function that takes the value")
        }
        if let modifier = node.modifiers.first {
            report(.unsupportedSyntax, at: position(of: modifier), item: "modifier '\(text(of: modifier))' on an extension", alternative: "put the access level on each member")
        }
        if !node.attributes.isEmpty {
            report(.unsupportedSyntax, at: at, item: "attribute \(text(of: node.attributes))")
        }
        let table = libraryExtensionMembers[owner] ?? NominalMembers()
        libraryExtensionMembers[owner] = table
        let reserved = libraryMemberNames(of: owner)
        for member in node.memberBlock.members {
            rejectUnsupportedLibraryExtensionMember(member.decl, of: name, owner: owner, reserved: reserved)
        }
        withDeclarationContext(owner) {
            declareLibraryExtensionMembers(node.memberBlock, owner: owner)
        }
    }

    private func rejectUnsupportedLibraryExtensionMember(_ declaration: DeclSyntax, of name: String, owner: TypeRef, reserved: Set<String>) {
        let at = position(of: declaration)
        let isColor = owner == .swiftUIValue("Color")
        let modifiers = declaration.asProtocol(WithModifiersSyntax.self)?.modifiers
        let memberIsStatic = modifiers.map(isStatic) ?? false
        if let function = declaration.as(FunctionDeclSyntax.self), !isNamedFunction(function) {
            report(.unsupportedSyntax, at: at, item: "operator \(function.name.text) in an extension of \(name)", alternative: "write a method or a free function with a name, as in func isClose(to other: \(name)) -> Bool")
            return
        }
        if declaration.is(InitializerDeclSyntax.self) {
            report(.unsupportedSyntax, at: at, item: "initializer in an extension of \(name)", alternative: "write a static func that returns the value, as in static func make(...) -> \(name)")
            return
        }
        for memberName in libraryExtensionMemberNames(declaration) where reserved.contains(memberName) {
            report(
                .unsupportedSyntax,
                at: at,
                item: "member \(memberName) of an extension of \(name), named like a member \(name) already has",
                alternative: "give it a name of its own, because Swift chooses between the two by rules the engine does not follow"
            )
        }
        if let modifiers, isMutating(modifiers) {
            report(.unsupportedSyntax, at: at, item: "mutating method in an extension of \(name)", alternative: "return the new value instead, as in func doubled() -> \(name)")
        }
        if let function = declaration.as(FunctionDeclSyntax.self),
           let value = function.signature.parameterClause.parameters.compactMap(\.defaultValue?.value).first(where: { !isPlainLiteral($0) }) {
            report(.unsupportedSyntax, at: position(of: value), item: "default value \(text(of: value)) in an extension of \(name)", alternative: "use a literal default, or pass the value at each call")
        }
        if let function = declaration.as(FunctionDeclSyntax.self), function.genericParameterClause != nil {
            report(.unsupportedSyntax, at: at, item: "generic method in an extension of \(name)", alternative: "write a free generic function that takes the value")
        }
        if returnsSomeView(declaration) {
            report(.unsupportedSyntax, at: at, item: "view helper in an extension of \(name)", alternative: "write a View struct that takes the value, or a method in extension View")
        }
        if isColor, !memberIsStatic, declaration.is(FunctionDeclSyntax.self) || declaration.is(VariableDeclSyntax.self) {
            report(.unsupportedSyntax, at: at, item: "instance member in an extension of Color", alternative: "declare static let or static var colors, as in static let brand = Color(red: 0.2, green: 0.4, blue: 0.8)")
        }
    }

    private func isPlainLiteral(_ value: ExprSyntax) -> Bool {
        let operand = value.as(PrefixOperatorExprSyntax.self).flatMap { $0.operator.text == "-" ? $0.expression : nil } ?? value
        if let string = operand.as(StringLiteralExprSyntax.self) {
            return !string.segments.contains { $0.is(ExpressionSegmentSyntax.self) }
        }
        return operand.is(IntegerLiteralExprSyntax.self) || operand.is(FloatLiteralExprSyntax.self) || operand.is(BooleanLiteralExprSyntax.self)
            || operand.is(NilLiteralExprSyntax.self)
    }

    private func isNamedFunction(_ node: FunctionDeclSyntax) -> Bool {
        if case .identifier = node.name.tokenKind { return true }
        return false
    }

    private func returnsSomeView(_ declaration: DeclSyntax) -> Bool {
        if let function = declaration.as(FunctionDeclSyntax.self) {
            return function.signature.returnClause.map { text(of: $0.type) == "some View" } == true
        }
        if let variable = declaration.as(VariableDeclSyntax.self) {
            return variable.bindings.contains { $0.typeAnnotation.map { text(of: $0.type) == "some View" } == true }
        }
        return false
    }

    private func libraryExtensionMemberNames(_ declaration: DeclSyntax) -> [String] {
        if let function = declaration.as(FunctionDeclSyntax.self) {
            return [function.name.text]
        }
        if let variable = declaration.as(VariableDeclSyntax.self) {
            return variable.bindings.compactMap { $0.pattern.as(IdentifierPatternSyntax.self)?.identifier.text }
        }
        return []
    }

    private func declareLibraryExtensionMembers(_ block: MemberBlockSyntax, owner: TypeRef) {
        for member in block.members {
            switch member.decl.as(DeclSyntaxEnum.self) {
            case .functionDecl(let node):
                declareFunction(node, owner: owner, isStatic: isStatic(node.modifiers))
            case .variableDecl(let node) where isStatic(node.modifiers):
                declareStaticProperties(node, owner: owner)
            case .variableDecl(let node):
                if node.bindings.contains(where: { $0.accessorBlock == nil }) {
                    report(.typeMismatch, at: position(of: node), item: "extensions must not contain stored properties")
                }
                rejectUnsupportedModifiers(node.modifiers, allowing: [])
                if !node.attributes.isEmpty {
                    report(.unsupportedSyntax, at: position(of: node), item: "attribute \(text(of: node.attributes))")
                }
                declareProperties(node, owner: owner, inExtension: true)
            case .initializerDecl:
                break
            default:
                report(.unsupportedSyntax, at: position(of: member), item: "this declaration in an extension of \(typeName(of: owner))", alternative: "declare computed properties, methods and static members")
            }
        }
    }

    func libraryExtensionContext() -> (type: TypeRef, selfVariable: Variable?)? {
        guard !libraryExtensionMembers.isEmpty else { return nil }
        var function: FunctionDecl? = currentFunction
        while let current = function {
            if let selfVariable = current.selfVariable {
                return isLibraryExtended(selfVariable.type) ? (solver.shallow(selfVariable.type), selfVariable) : nil
            }
            if let owner = staticFunctionOwners[ObjectIdentifier(current)] {
                return isLibraryExtended(owner) ? (solver.shallow(owner), nil) : nil
            }
            function = current.parent
        }
        return nil
    }

    func libraryExtensionFileScopeBase(_ name: String, found: NameLookup?, at: Int32) throws -> Expr? {
        guard let context = libraryExtensionContext(), isFileScopeOrMissing(found) else { return nil }
        if let base = try implicitLibraryMemberBase(name, at: at) {
            return base
        }
        let isProgramGlobal = found != nil || globalFunctions[name] != nil || genericGlobalFunctions[name] != nil
        let isLibraryGlobal = standardLibraryFunctionNames.contains(name) && !globalNamesNoLibraryTypeDeclares.contains(name)
        guard isProgramGlobal || isLibraryGlobal else { return nil }
        throw failure(
            .unsupportedSyntax,
            at: at,
            item: "\(name) without a base inside an extension of \(typeName(of: context.type)), where Swift looks for a member of \(typeName(of: context.type)) named \(name) first",
            alternative: "pass the value as a parameter, or call the code from outside the extension"
        )
    }

    func implicitLibraryMemberBase(_ name: String, at: Int32) throws -> Expr? {
        guard let context = libraryExtensionContext(), libraryMemberNames(of: context.type).contains(name) else { return nil }
        if name == "min" || name == "max" {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "\(name) without a base inside an extension of \(typeName(of: context.type)), which Swift reads as \(typeName(of: context.type)).\(name)",
                alternative: "compare the values with if, or call a function declared outside the extension"
            )
        }
        guard let selfVariable = context.selfVariable else {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "\(name) without a base inside a static member of an extension of \(typeName(of: context.type))",
                alternative: "write \(typeName(of: context.type)).\(name)"
            )
        }
        recordUse(of: selfVariable)
        return Expr(.variable(selfVariable), type: context.type, position: at)
    }

    func libraryExtensionValueMember(_ name: String, base: Expr, at: Int32) throws -> Expr? {
        guard !libraryExtensionMembers.isEmpty, let table = libraryExtensionMembers[solver.shallow(base.type)] else { return nil }
        if let getter = table.computed[name] {
            try requireAccess(isPrivate: getter.isPrivate, in: base.type, name, at: at)
            return Expr(.call(getter, [base]), type: getter.result, position: at)
        }
        if table.methods[name] != nil {
            throw failure(.unsupportedSyntax, at: at, item: "method \(name) used as a value", alternative: "call it inside a closure, as in { value.\(name)() }")
        }
        if table.staticProperties[name] != nil || table.staticMethods[name] != nil {
            throw failure(.unknownName, at: at, item: "static member '\(name)' used on an instance", alternative: "write \(typeName(of: base.type)).\(name)")
        }
        return nil
    }

    func libraryExtensionStaticOwner(_ baseSyntax: ExprSyntax) -> TypeRef? {
        guard !libraryExtensionMembers.isEmpty, let typeName = baseSyntax.as(DeclReferenceExprSyntax.self)?.baseName.text,
              lookup(typeName) == nil, nominalType(named: typeName) == nil, let owner = extendableLibraryType(named: typeName),
              isLibraryExtended(owner) else { return nil }
        return owner
    }
}
