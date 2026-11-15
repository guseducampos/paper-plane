import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let trimmedCharacterSets: [String: Int] = ["whitespaces": 0, "whitespacesAndNewlines": 1, "newlines": 2]
private let wrapInString = "wrap it in String(...) first"

extension Resolver {
    func textMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        let type = solver.shallow(base.type)
        if type == .character {
            throw failure(.unsupportedMember, at: at, item: "Character.\(name)", alternative: "convert it with String(...) first")
        }
        let typeName = solver.describe(type)
        switch name {
        case "count": return Expr(.builtin(.stringCount, [base]), type: .int, position: at)
        case "isEmpty": return Expr(.builtin(.stringIsEmpty, [base]), type: .bool, position: at)
        case "first": return library(.firstCharacter, [base], .optional(.character), at: at)
        case "last": return library(.lastCharacter, [base], .optional(.character), at: at)
        case "capitalized":
            try requireFoundation("\(typeName).capitalized", at: at)
            return library(.capitalized, [base], .string, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "\(typeName).\(name)", alternative: type == .substring ? wrapInString : nil)
        }
    }

    func textMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let type = solver.shallow(base.type)
        let typeName = solver.describe(type)
        if type == .character {
            throw failure(.unsupportedMember, at: at, item: "Character.\(name)", alternative: "convert it with String(...) first")
        }
        switch name {
        case "uppercased", "lowercased":
            try noArguments(callArguments, name: name, at: at)
            return Expr(.builtin(name == "uppercased" ? .stringUppercased : .stringLowercased, [base]), type: .string, position: at)
        case "hasPrefix", "hasSuffix":
            let value = try textArgument(callArguments, label: nil, name: name, at: at)
            return Expr(.builtin(name == "hasPrefix" ? .stringHasPrefix : .stringHasSuffix, [base, value]), type: .bool, position: at)
        case "contains" where !isPredicateCall(callArguments):
            let value = try textArgument(callArguments, label: nil, name: name, acceptsCharacter: true, at: at)
            let isCharacter = solver.shallow(value.type) == .character
            let function: LibraryFunction = importsSwiftUI && !isCharacter ? .containsText : .containsCharacters
            return library(function, [base, value], .bool, at: at)
        case "localizedCaseInsensitiveContains", "localizedStandardContains":
            try requireFoundation("\(typeName).\(name)", at: at)
            let value = try textArgument(callArguments, label: nil, name: name, at: at)
            let function: LibraryFunction = name == "localizedStandardContains" ? .localizedStandardContains : .localizedCaseInsensitiveContains
            return library(function, [base, value], .bool, at: at)
        case "trimmingCharacters":
            try requireFoundation("\(typeName).trimmingCharacters", at: at)
            return library(.trimming, [base, try trimmedSet(callArguments, at: at)], .string, at: at)
        case "replacingOccurrences":
            try requireFoundation("\(typeName).replacingOccurrences", at: at)
            let items = callArguments.items
            guard items.count == 2, items[0].label == "of", items[1].label == "with" else {
                throw failure(.unsupportedMember, at: at, item: "replacingOccurrences(\(labelList(callArguments)))", alternative: "write replacingOccurrences(of:with:)")
            }
            let target = try coerce(try expression(items[0].value, expected: .string), to: .string, syntax: items[0].value)
            let replacement = try coerce(try expression(items[1].value, expected: .string), to: .string, syntax: items[1].value)
            return library(.replacingOccurrences, [base, target, replacement], .string, at: at)
        case "components":
            try requireFoundation("\(typeName).components", at: at)
            let separator = try textArgument(callArguments, label: "separatedBy", name: name, at: at)
            return library(.components, [base, separator], .array(.string), at: at)
        case "split":
            return library(.split, [base, try splitSeparator(callArguments, at: at)], .array(.substring), at: at)
        case "prefix", "suffix", "dropFirst", "dropLast":
            let count = try sliceCount(callArguments, name: name, at: at)
            let functions: [String: LibraryFunction] = ["prefix": .prefix, "suffix": .suffix, "dropFirst": .dropFirst, "dropLast": .dropLast]
            return library(functions[name] ?? .prefix, [base, count], .substring, at: at)
        case "reversed":
            try noArguments(callArguments, name: name, at: at)
            let characters = library(.characters, [base], .array(.character), at: at)
            return library(.arrayReversed, [characters], .sequence(.reversed, .character), at: at)
        case "padding":
            throw failure(.unsupportedMember, at: at, item: "\(typeName).padding", alternative: "build the padding with String(repeating:count:)")
        default:
            throw failure(.unsupportedMember, at: at, item: "\(typeName).\(name)", alternative: type == .substring ? wrapInString : nil)
        }
    }

    func noArguments(_ callArguments: CallArguments, name: String, at: Int32) throws {
        guard callArguments.items.isEmpty else {
            throw failure(.wrongArguments, at: at, item: "\(name) takes no arguments")
        }
    }

    private func textArgument(_ callArguments: CallArguments, label: String?, name: String, acceptsCharacter: Bool = false, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == label else {
            throw failure(.unsupportedMember, at: at, item: "\(name)(\(labelList(callArguments)))", alternative: "write \(name)(\(label.map { "\($0): " } ?? "")text)")
        }
        let value = try expression(argument.value, expected: .string)
        switch solver.shallow(value.type) {
        case .string, .substring:
            return value
        case .character where acceptsCharacter:
            return value
        default:
            return try coerce(value, to: .string, syntax: argument.value)
        }
    }

    private func trimmedSet(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "in",
              let member = argument.value.as(MemberAccessExprSyntax.self),
              member.base == nil || member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "CharacterSet",
              let code = trimmedCharacterSets[member.declName.baseName.text] else {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "trimmingCharacters(\(callArguments.items.map { text(of: $0.value) }.joined(separator: ", ")))",
                alternative: "trim .whitespaces, .whitespacesAndNewlines or .newlines"
            )
        }
        return integerConstant(code, at: at)
    }

    private func splitSeparator(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "separator" else {
            throw failure(.unsupportedMember, at: at, item: "split(\(labelList(callArguments)))", alternative: "write split(separator: \",\")")
        }
        if let literal = argument.value.as(StringLiteralExprSyntax.self), literal.openingPounds == nil,
           let value = literal.representedLiteralValue, !value.isEmpty {
            return Expr(.stringLiteral(value), type: .string, position: at)
        }
        let value = try expression(argument.value)
        guard solver.shallow(value.type) == .character else {
            throw failure(.unsupportedSyntax, at: at, item: "split separator \(text(of: argument.value))", alternative: "write the separator as a non-empty string literal, such as \",\"")
        }
        return value
    }

    func sliceCount(_ callArguments: CallArguments, name: String, at: Int32) throws -> Expr {
        if callArguments.items.isEmpty, name == "dropFirst" || name == "dropLast" {
            return integerConstant(1, at: at)
        }
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil, !argument.isTrailingClosure else {
            throw failure(.unsupportedMember, at: at, item: "\(name)(\(labelList(callArguments)))", alternative: "write \(name)(count)")
        }
        return try coerce(try expression(argument.value, expected: .int), to: .int, syntax: argument.value)
    }

    func textualLiteral(_ syntax: FoldedExpr, matching type: TypeRef) throws -> Expr? {
        guard case .leaf(let leaf) = syntax, let literal = leaf.as(StringLiteralExprSyntax.self), literal.openingPounds == nil,
              let value = literal.representedLiteralValue else { return nil }
        var target = solver.shallow(type)
        var isOptional = false
        if case .optional(let wrapped) = target {
            target = solver.shallow(wrapped)
            isOptional = true
        }
        guard target == .character || target == .substring else { return nil }
        let at = position(of: leaf)
        if target == .character, value.count != 1 {
            throw failure(.typeMismatch, at: at, item: "\"\(value)\" is not a single Character")
        }
        let typed = Expr(.stringLiteral(value), type: target, position: at)
        return isOptional ? Expr(.optionalWrap(typed), type: .optional(target), position: at) : typed
    }

    func stringInitializerReference(expected: TypeRef?, at: Int32) throws -> Expr {
        guard let expected, case .function(let parameters, let result) = solver.shallow(expected), parameters.count == 1,
              !solver.isUnresolved(parameters[0]) else {
            throw failure(.unsupportedSyntax, at: at, item: "String.init used as a value", alternative: "pass it to a function such as map, or write { String($0) }")
        }
        guard solver.unify(result, .string) else {
            throw failure(.typeMismatch, at: at, item: "String.init gives String, expected \(solver.describe(result))")
        }
        let function = FunctionDecl(name: "closure", position: at)
        function.parent = currentFunction
        allFunctions.append(function)
        let parameter = Variable(name: "$0", isMutable: false, type: parameters[0], owner: function)
        function.parameters = [Parameter(label: nil, variable: parameter, defaultValue: nil)]
        function.result = .string
        let value = Expr(.variable(parameter), type: parameters[0], position: at)
        let converted: Expr
        if case .sequence(.reversed, let element) = solver.shallow(parameters[0]), solver.shallow(element) == .character {
            converted = library(.joinedCharacters, [value], .string, at: at)
        } else {
            deferredChecks.append(.stringConvertible(parameters[0], position: at))
            converted = Expr(.builtin(.stringConversion, [value]), type: .string, position: at)
        }
        function.body = [.returnValue(converted, position: at)]
        return Expr(.closure(function), type: function.functionType, position: at)
    }
}
