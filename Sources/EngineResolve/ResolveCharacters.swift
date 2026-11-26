import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let characterProperties: [String: CharacterProperty] = Dictionary(
    uniqueKeysWithValues: CharacterProperty.allCases.map { (String(describing: $0), $0) }
)
private let characterNumbers: [String: CharacterNumber] = [
    "wholeNumberValue": .wholeNumberValue,
    "hexDigitValue": .hexDigitValue,
]
private let characterSequenceMethods: Set<String> = [
    "map", "compactMap", "flatMap", "forEach", "reduce", "allSatisfy", "min", "max", "sorted", "enumerated", "randomElement", "shuffled",
]
private let characterPredicateMethods: Set<String> = ["contains", "first", "count"]
private let stringIndexNames: Set<String> = [
    "startIndex", "endIndex", "indices", "index", "firstIndex", "lastIndex", "formIndex", "distance", "range", "ranges", "firstRange",
]
private let scalarViewNames: Set<String> = ["unicodeScalars", "utf8", "utf16", "utf8CString"]
let stringIndexAlternative = "use Array(text) with Int indexes, or prefix, suffix, dropFirst and dropLast"
private let scalarViewAlternative = "iterate the Characters, as in for character in text, and use Character members such as isLetter or isASCII"
private let asciiValueAlternative = "write Int(character.asciiValue!) or Int(character.asciiValue ?? 0), or compare character.asciiValue with nil; asciiValue is a UInt8, which the engine does not have"
private let largestUInt8: UInt = 255
private let indicConjunctLinkers: Set<UInt32> = [0x094D, 0x09CD, 0x0ACD, 0x0B4D, 0x0C4D, 0x0D4D]

func isCharacterLiteralForSwiftc(_ value: String) -> Bool {
    value.count == 1 && !joinsAnIndicConjunct(value)
}

private func joinsAnIndicConjunct(_ value: String) -> Bool {
    var sawLinker = false
    for scalar in value.unicodeScalars {
        if sawLinker, scalar.properties.generalCategory == .otherLetter {
            return true
        }
        if indicConjunctLinkers.contains(scalar.value) {
            sawLinker = true
        }
    }
    return false
}

extension Resolver {
    func characterArray(_ text: Expr, at: Int32) -> Expr {
        library(.characters, [text], .array(.character), at: at)
    }

    func characterMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        if let property = characterProperties[name] {
            return library(.characterProperty, [base, integerConstant(property.rawValue, at: at)], .bool, at: at)
        }
        if let number = characterNumbers[name] {
            return library(.characterNumber, [base, integerConstant(number.rawValue, at: at)], .optional(.int), at: at)
        }
        if name == "asciiValue" {
            throw failure(.unsupportedMember, at: at, item: "Character.asciiValue used as a UInt8", alternative: asciiValueAlternative)
        }
        if scalarViewNames.contains(name) {
            throw failure(.unsupportedMember, at: at, item: "Character.\(name)", alternative: scalarViewAlternative)
        }
        throw failure(.unsupportedMember, at: at, item: "Character.\(name)")
    }

    func characterMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        switch name {
        case "uppercased", "lowercased":
            try noArguments(callArguments, name: name, at: at)
            return Expr(.builtin(name == "uppercased" ? .stringUppercased : .stringLowercased, [base]), type: .string, position: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Character.\(name)")
        }
    }

    func asciiValue(of base: Expr, at: Int32) -> Expr {
        library(.characterNumber, [base, integerConstant(CharacterNumber.asciiValue.rawValue, at: at)], .optional(.int), at: at)
    }

    func asciiValueMember(in syntax: ExprSyntax) -> MemberAccessExprSyntax? {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.base != nil,
              member.declName.baseName.text == "asciiValue", member.declName.argumentNames == nil else { return nil }
        return member
    }

    func asciiValueConversionMember(in syntax: ExprSyntax) throws -> MemberAccessExprSyntax? {
        if let unwrapped = syntax.as(ForceUnwrapExprSyntax.self) {
            return asciiValueMember(in: unwrapped.expression)
        }
        guard let sequence = syntax.as(SequenceExprSyntax.self), sequence.elements.count == 3 else { return nil }
        let parts = Array(sequence.elements)
        guard let member = asciiValueMember(in: parts[0]), parts[1].as(BinaryOperatorExprSyntax.self)?.operator.text == "??",
              let literal = parts[2].as(IntegerLiteralExprSyntax.self) else { return nil }
        guard let value = integerLiteralMagnitude(literal.literal.text), value <= largestUInt8 else { return nil }
        return member
    }

    func withPermittedAsciiValue<Result>(_ member: MemberAccessExprSyntax?, _ body: () throws -> Result) rethrows -> Result {
        let outer = permittedAsciiValueNode
        permittedAsciiValueNode = member?.id
        defer { permittedAsciiValueNode = outer }
        return try body()
    }

    func consumePermittedAsciiValue(_ node: MemberAccessExprSyntax) -> Bool {
        guard node.declName.baseName.text == "asciiValue", permittedAsciiValueNode == node.id else { return false }
        permittedAsciiValueNode = nil
        return true
    }

    func characterInitializer(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil, !argument.isTrailingClosure else {
            throw failure(.unsupportedMember, at: at, item: "Character(\(labelList(callArguments)))", alternative: "write Character(\"a\") with a one-character literal")
        }
        if let literal = argument.value.as(StringLiteralExprSyntax.self), literal.openingPounds == nil, let value = literal.representedLiteralValue {
            guard value.count == 1 else {
                throw failure(.unsupportedSyntax, at: at, item: "Character(\"\(value)\") from a literal that is not one Character, which traps", alternative: "write a literal holding one Character")
            }
            return Expr(.stringLiteral(value), type: .character, position: at)
        }
        let value = try expression(argument.value)
        switch solver.shallow(value.type) {
        case .string:
            throw failure(.unsupportedSyntax, at: at, item: "Character(_:) from a String value, which traps unless it holds exactly one Character", alternative: "use text.first, which gives a Character?")
        default:
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: at, item: "Character cannot be initialized from \(solver.describe(value.type))", alternative: "pass a one-character string literal")
        }
    }

    func typedTextLiteral(_ value: String, as expected: TypeRef?, at: Int32) throws -> Expr? {
        guard let expected else { return nil }
        var target = solver.shallow(expected)
        if case .optional(let wrapped) = target { target = solver.shallow(wrapped) }
        guard target == .character || target == .substring else { return nil }
        if target == .character, !isCharacterLiteralForSwiftc(value) {
            throw failure(.typeMismatch, at: at, item: "\"\(value)\" is not a single Character")
        }
        solver.recordNonDefaultLiteral()
        return Expr(.stringLiteral(value), type: target, position: at)
    }

    func stringIndexRejection(_ typeName: String, _ name: String, at: Int32) -> ResolveAbort? {
        if stringIndexNames.contains(name) {
            return failure(.unsupportedMember, at: at, item: "\(typeName).\(name), which uses String.Index", alternative: stringIndexAlternative)
        }
        if scalarViewNames.contains(name) {
            return failure(.unsupportedMember, at: at, item: "\(typeName).\(name)", alternative: scalarViewAlternative)
        }
        return nil
    }

    func characterCollectionMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        let isPredicate = characterPredicateMethods.contains(name) && isPredicateCall(callArguments)
        if characterSequenceMethods.contains(name) || isPredicate {
            return try arrayMethod(name, base: characterArray(base, at: at), element: .character, callArguments, at: at)
        }
        switch name {
        case "filter":
            return try filteredText(base, callArguments, at: at)
        case "prefix" where takesLeadingPredicate(callArguments), "drop" where takesLeadingPredicate(callArguments):
            return try leadingCharacters(name == "prefix", base: base, callArguments, at: at)
        case "split":
            return try splitText(base, callArguments, at: at)
        case "append":
            return try appendToText(base, callArguments, at: at)
        default:
            return nil
        }
    }

    private func takesLeadingPredicate(_ callArguments: CallArguments) -> Bool {
        guard callArguments.items.count == 1, let argument = callArguments.items.first else { return false }
        return argument.label == "while" || (argument.label == nil && argument.isTrailingClosure)
    }

    private func filteredText(_ base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let characters = try arrayMethod("filter", base: characterArray(base, at: at), element: .character, callArguments, at: at)
        if let expected = methodCallExpectation, case .array = solver.shallow(expected) {
            return characters
        }
        let type: TypeRef = solver.shallow(base.type) == .substring ? .substring : .string
        return library(.joinedCharacters, [characters], type, at: at)
    }

    private func leadingCharacters(_ isPrefix: Bool, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let name = isPrefix ? "prefix(while:)" : "drop(while:)"
        let function = try closureArgument(callArguments, label: "while", type: .function(parameters: [.character], result: .bool), name: name, at: at)
        let locals = LoopLocals(resolver: self, at: at)
        let text = locals.variable("$text", base.type, mutable: false)
        let characters = locals.variable("$characters", .array(.character), mutable: false)
        let callee = locals.variable("$body", function.type, mutable: false)
        let taken = locals.variable("$taken", .int)
        let result = locals.variable("", .substring)
        let loop = JumpTarget()
        let count = Expr(.builtin(.arrayCount, [locals.read(characters)]), type: .int, position: at)
        let item = Expr(.subscriptGet(locals.read(characters), locals.read(taken)), type: .character, position: at)
        let keeps = locals.call(callee, [item], result: .bool)
        let body: [Stmt] = [
            .ifElse([.boolean(Expr(.logicalNot(keeps), type: .bool, position: at))], then: [.breakTo(loop)], otherwise: []),
            .compoundAssign(.add, target: locals.read(taken), value: locals.integer(1), position: at),
        ]
        let slice = library(isPrefix ? .prefix : .dropFirst, [locals.read(text), locals.read(taken)], .substring, at: at)
        let statements: [Stmt] = [
            .declare(text, base),
            .declare(callee, function),
            .declare(characters, characterArray(locals.read(text), at: at)),
            .declare(taken, locals.integer(0)),
            .whileLoop([.boolean(Expr(.comparison(.less, locals.read(taken), count), type: .bool, position: at))], body: body, target: loop),
            locals.assign(result, slice),
        ]
        return locals.value(statements, result: result)
    }

    private func appendToText(_ base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil || argument.label == "contentsOf" else {
            throw failure(.wrongArguments, at: at, item: "append takes one String or Character, or contentsOf: a String")
        }
        try requireMutable(base, at: at, item: "append on an immutable string")
        let isSubstring = solver.shallow(base.type) == .substring
        let element: TypeRef = argument.label == nil && isSubstring ? .character : .string
        let value = try expression(argument.value, expected: element)
        let accepted: [TypeRef] = argument.label != nil ? [.string, .substring] : isSubstring ? [.character] : [.string, .character]
        let operand = accepted.contains(solver.shallow(value.type)) ? value : try coerce(value, to: element, syntax: argument.value)
        let locals = LoopLocals(resolver: self, at: at)
        let done = locals.variable("", .void)
        return locals.value([.compoundAssign(.add, target: base, value: operand, position: at)], result: done)
    }

    private func splitText(_ base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        var remaining = callArguments.items[...]
        var separator: Expr?
        var maxSplits = integerConstant(Int.max, at: at)
        var omitsEmpty = boolConstant(true, at: at)
        var isSeparator: Expr?
        if let first = remaining.first, first.label == "separator" {
            separator = try splitSeparator(first, at: at)
            remaining = remaining.dropFirst()
        }
        if let next = remaining.first, next.label == "maxSplits" {
            maxSplits = try coerce(try expression(next.value, expected: .int), to: .int, syntax: next.value)
            remaining = remaining.dropFirst()
        }
        if let next = remaining.first, next.label == "omittingEmptySubsequences" {
            omitsEmpty = try coerce(try expression(next.value, expected: .bool), to: .bool, syntax: next.value)
            remaining = remaining.dropFirst()
        }
        if separator == nil, let next = remaining.first, next.label == "whereSeparator" || (next.label == nil && next.isTrailingClosure) {
            let type = TypeRef.function(parameters: [.character], result: .bool)
            isSeparator = try coerce(try expression(next.value, expected: type), to: type, syntax: next.value)
            remaining = remaining.dropFirst()
        }
        guard remaining.isEmpty, separator != nil || isSeparator != nil else {
            throw failure(.unsupportedMember, at: at, item: "split(\(labelList(callArguments)))", alternative: "write split(separator:maxSplits:omittingEmptySubsequences:) or split(maxSplits:omittingEmptySubsequences:whereSeparator:)")
        }
        if let separator {
            let usesCharacterOverload = boolConstant(splitsOnOneCharacter(separator), at: at)
            return library(.split, [base, separator, maxSplits, omitsEmpty, usesCharacterOverload], .array(.substring), at: at)
        }
        guard let isSeparator else { throw ResolveAbort() }
        return splitLoop(base, maxSplits: maxSplits, omitsEmpty: omitsEmpty, isSeparator: isSeparator, at: at)
    }

    private func splitsOnOneCharacter(_ separator: Expr) -> Bool {
        guard case .stringLiteral(let value) = separator.kind, solver.shallow(separator.type) == .string else { return true }
        return isCharacterLiteralForSwiftc(value)
    }

    private func splitSeparator(_ argument: CallArgument, at: Int32) throws -> Expr {
        if let literal = argument.value.as(StringLiteralExprSyntax.self), literal.openingPounds == nil,
           let value = literal.representedLiteralValue, !value.isEmpty {
            return Expr(.stringLiteral(value), type: .string, position: at)
        }
        let value = try expression(argument.value)
        guard solver.shallow(value.type) == .character else {
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.unsupportedSyntax, at: at, item: "split separator \(text(of: argument.value))", alternative: "write the separator as a non-empty string literal, such as \",\", or a Character")
        }
        return value
    }

    private func splitLoop(_ base: Expr, maxSplits: Expr, omitsEmpty: Expr, isSeparator: Expr, at: Int32) -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let characters = locals.variable("$characters", .array(.character), mutable: false)
        let limit = locals.variable("$maxSplits", .int, mutable: false)
        let omits = locals.variable("$omits", .bool, mutable: false)
        let callee = locals.variable("$body", isSeparator.type, mutable: false)
        let count = locals.variable("$count", .int, mutable: false)
        let bounds = locals.variable("$bounds", .array(.int))
        let start = locals.variable("$start", .int)
        let index = locals.variable("$index", .int)
        let splits = locals.variable("$splits", .int)
        let appended = locals.variable("$appended", .bool)
        let result = locals.variable("", .array(.substring))
        let loop = JumpTarget()
        func compare(_ op: ComparisonOperator, _ left: Expr, _ right: Expr) -> Expr {
            Expr(.comparison(op, left, right), type: .bool, position: at)
        }
        func both(_ left: Expr, _ right: Expr) -> Expr {
            Expr(.logicalAnd(left, right), type: .bool, position: at)
        }
        func either(_ left: Expr, _ right: Expr) -> Expr {
            Expr(.logicalOr(left, right), type: .bool, position: at)
        }
        func not(_ value: Expr) -> Expr {
            Expr(.logicalNot(value), type: .bool, position: at)
        }
        func appendRange(from lower: Expr, to upper: Expr) -> [Stmt] {
            [
                .expression(Expr(.builtin(.arrayAppend, [locals.read(bounds), lower]), type: .void, position: at)),
                .expression(Expr(.builtin(.arrayAppend, [locals.read(bounds), upper]), type: .void, position: at)),
            ]
        }
        let item = Expr(.subscriptGet(locals.read(characters), locals.read(index)), type: .character, position: at)
        let separates = locals.call(callee, [item], result: .bool)
        let emptyAndOmitted = both(compare(.equal, locals.read(start), locals.read(index)), locals.read(omits))
        let reachedLimit = both(locals.read(appended), compare(.equal, locals.read(splits), locals.read(limit)))
        let atSeparator: [Stmt] = [
            locals.assign(appended, not(emptyAndOmitted)),
            .ifElse([.boolean(locals.read(appended))], then: appendRange(from: locals.read(start), to: locals.read(index)) + [
                .compoundAssign(.add, target: locals.read(splits), value: locals.integer(1), position: at),
            ], otherwise: []),
            .compoundAssign(.add, target: locals.read(index), value: locals.integer(1), position: at),
            locals.assign(start, locals.read(index)),
            .ifElse([.boolean(reachedLimit)], then: [.breakTo(loop)], otherwise: []),
        ]
        let body: [Stmt] = [
            .ifElse([.boolean(separates)], then: atSeparator, otherwise: [
                .compoundAssign(.add, target: locals.read(index), value: locals.integer(1), position: at),
            ]),
        ]
        let continues = both(compare(.notEqual, locals.read(limit), locals.integer(0)), compare(.less, locals.read(index), locals.read(count)))
        let keepsTail = either(compare(.notEqual, locals.read(start), locals.read(count)), not(locals.read(omits)))
        let statements: [Stmt] = [
            .declare(characters, characterArray(base, at: at)),
            .declare(limit, maxSplits),
            .declare(omits, omitsEmpty),
            .declare(callee, isSeparator),
            .expression(library(.checkSplitCount, [locals.read(limit)], .void, at: at)),
            .declare(count, Expr(.builtin(.arrayCount, [locals.read(characters)]), type: .int, position: at)),
            .declare(bounds, Expr(.arrayLiteral([]), type: .array(.int), position: at)),
            .declare(start, locals.integer(0)),
            .declare(index, locals.integer(0)),
            .declare(splits, locals.integer(0)),
            .declare(appended, boolConstant(false, at: at)),
            .whileLoop([.boolean(continues)], body: body, target: loop),
            .ifElse([.boolean(keepsTail)], then: appendRange(from: locals.read(start), to: locals.read(count)), otherwise: []),
            locals.assign(result, library(.splitCharacterRanges, [locals.read(characters), locals.read(bounds)], .array(.substring), at: at)),
        ]
        return locals.value(statements, result: result)
    }
}
