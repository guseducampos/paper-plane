import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

let foundationImportAlternative = "add import SwiftUI, which brings Foundation"

extension Resolver {
    func library(_ function: LibraryFunction, _ arguments: [Expr], _ type: TypeRef, at: Int32) -> Expr {
        Expr(.builtin(.library(function), arguments), type: type, position: at)
    }

    func integerConstant(_ value: Int, at: Int32) -> Expr {
        Expr(.integerLiteral(value, Double(value)), type: .int, position: at)
    }

    func boolConstant(_ value: Bool, at: Int32) -> Expr {
        Expr(.boolLiteral(value), type: .bool, position: at)
    }

    func requireFoundation(_ item: String, at: Int32) throws {
        guard importsSwiftUI else {
            throw failure(.unknownName, at: at, item: item, alternative: foundationImportAlternative)
        }
    }

    func labelList(_ callArguments: CallArguments) -> String {
        callArguments.items.map { "\($0.label ?? "_"):" }.joined()
    }

    func floatConversion(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
            throw failure(.unsupportedMember, at: at, item: "CGFloat(\(labelList(callArguments)))", alternative: "write CGFloat(value)")
        }
        let value = try expression(argument.value, expected: .double)
        settleLiteralBase(value)
        switch solver.shallow(value.type) {
        case .int:
            return Expr(.builtin(.numericConversion, [value]), type: .double, position: at)
        case .double:
            return value
        default:
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: at, item: "CGFloat cannot be initialized from \(solver.describe(value.type))", alternative: "pass an Int or a Double")
        }
    }

    func numericConversion(_ target: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        let name = target == .int ? "Int" : "Double"
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
            throw failure(.unsupportedMember, at: at, item: "\(name)(\(labelList(callArguments)))", alternative: "write \(name)(value) or \(name)(text)")
        }
        let member = try asciiValueConversionMember(in: argument.value)
        let value = try withPermittedAsciiValue(member) { try expression(argument.value) }
        if isDirectNumberLiteral(value), solver.unify(value.type, target) {
            return value
        }
        switch solver.shallow(value.type) {
        case .string, .substring:
            let parse: LibraryFunction = target == .int ? .parseInt : .parseDouble
            return library(parse, [value], .optional(target), at: at)
        case .character:
            throw failure(.typeMismatch, at: at, item: "\(name) cannot be initialized from Character", alternative: "write \(name)(String(character))")
        default:
            deferredChecks.append(.numericArgument(value.type, item: name, position: at))
            return Expr(.builtin(.numericConversion, [value]), type: target, position: at)
        }
    }

    private func isDirectNumberLiteral(_ value: Expr) -> Bool {
        switch value.kind {
        case .integerLiteral, .floatLiteral: true
        default: false
        }
    }

    func stringInitializer(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        let items = callArguments.items
        switch items.first?.label {
        case "format":
            return try formattedString(callArguments, at: at)
        case "repeating" where items.count == 2 && items[1].label == "count":
            let text = try expression(items[0].value, expected: .string)
            let textValue = solver.shallow(text.type) == .character ? text : try coerce(text, to: .string, syntax: items[0].value)
            let count = try coerce(try expression(items[1].value, expected: .int), to: .int, syntax: items[1].value)
            return library(.repeating, [textValue, count], .string, at: at)
        case "describing" where items.count == 1:
            let value = try describedGeometry(try expression(items[0].value))
            deferredChecks.append(.describable(value.type, position: items[0].position, value: value, owner: currentFunction))
            return Expr(.interpolation([value]), type: .string, position: at)
        case nil where items.count == 1:
            let value = try expression(items[0].value)
            if case .sequence(.reversed, let element) = solver.shallow(value.type), solver.shallow(element) == .character {
                return library(.joinedCharacters, [value], .string, at: at)
            }
            if case .array(let element) = solver.shallow(value.type), solver.shallow(element) == .character {
                return library(.joinedCharacters, [value], .string, at: at)
            }
            deferredChecks.append(.stringConvertible(value.type, position: at))
            return Expr(.builtin(.stringConversion, [value]), type: .string, position: at)
        default:
            throw failure(
                .unsupportedMember,
                at: at,
                item: "String(\(labelList(callArguments)))",
                alternative: "write String(value), String(describing:), String(format:) or String(repeating:count:)"
            )
        }
    }

    private func formattedString(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        try requireFoundation("String(format:)", at: at)
        let items = callArguments.items
        guard let formatSyntax = items.first?.value.as(StringLiteralExprSyntax.self), formatSyntax.openingPounds == nil,
              let format = formatSyntax.representedLiteralValue else {
            throw failure(.unsupportedSyntax, at: at, item: "String(format:) with a format that is not a string literal", alternative: "write the format as a literal, such as \"%.2f\"")
        }
        guard let conversions = formatConversions(format) else {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "format \"\(format)\"",
                alternative: "use %d, %x, %f or %@ with a width and precision of at most two digits, and no * or positional arguments"
            )
        }
        let values = Array(items.dropFirst())
        if let labeled = values.first(where: { $0.label != nil }) {
            throw failure(.unsupportedMember, at: labeled.position, item: "String(format:) argument \(labeled.label ?? "_"):")
        }
        guard values.count == conversions.count else {
            throw failure(.wrongArguments, at: at, item: "format \"\(format)\" takes \(conversions.count) arguments, got \(values.count)")
        }
        var arguments = [Expr(.stringLiteral(format), type: .string, position: at)]
        for (argument, conversion) in zip(values, conversions) {
            let start = solver.variableCount
            let value = try expression(argument.value)
            solver.applyLiteralDefaults(from: start)
            let expected: TypeRef
            switch conversion {
            case .integer: expected = .int
            case .floating: expected = .double
            case .object: expected = .string
            }
            guard solver.shallow(value.type) == expected else {
                if solver.isPoisoned(value.type) { throw ResolveAbort() }
                throw failure(
                    .typeMismatch,
                    at: argument.position,
                    item: "format \"\(format)\" expects \(solver.describe(expected)) here, got \(solver.describe(value.type))",
                    alternative: "match each conversion to its argument: %d for Int, %f for Double, %@ for String"
                )
            }
            arguments.append(value)
        }
        return library(.format, arguments, .string, at: at)
    }

    func numberTypeStaticCall(_ typeName: String, _ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        switch (typeName, name) {
        case ("Int", "random"), ("Double", "random"):
            let type: TypeRef = typeName == "Int" ? .int : .double
            guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == "in" else {
                throw failure(.unsupportedMember, at: at, item: "\(typeName).random(\(labelList(callArguments)))", alternative: "write \(typeName).random(in: lower..<upper)")
            }
            return try randomValue(argument.value, type: type, at: at)
        case ("Bool", "random"):
            guard callArguments.items.isEmpty else {
                throw failure(.unsupportedMember, at: at, item: "Bool.random(\(labelList(callArguments)))", alternative: "write Bool.random()")
            }
            return library(.randomBool, [], .bool, at: at)
        default:
            return nil
        }
    }

    private func randomValue(_ syntax: ExprSyntax, type: TypeRef, at: Int32) throws -> Expr {
        if let range = try rangeBounds(syntax) {
            let lower = try coerceResolved(range.lower, to: type, at: at)
            let upper = try coerceResolved(range.upper, to: type, at: at)
            return library(type == .int ? .randomInt : .randomDouble, [lower, upper, boolConstant(range.inclusive, at: at)], type, at: at)
        }
        guard type == .int else {
            throw failure(.unsupportedSyntax, at: at, item: "Double.random with a stored range", alternative: "write the range in the call, as in Double.random(in: 0..<1)")
        }
        let value = try expression(syntax)
        guard case .range(let closed) = solver.shallow(value.type) else {
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: at, item: "random(in:) takes a range, got \(solver.describe(value.type))")
        }
        let range = Variable(name: "", isMutable: true, type: value.type, owner: currentFunction)
        let read = Expr(.variable(range), type: value.type, position: at)
        let result = Variable(name: "", isMutable: true, type: .int, owner: currentFunction)
        let lower = library(.rangeLowerBound, [read], .int, at: at)
        let upper = library(.rangeUpperBound, [read], .int, at: at)
        let pick = library(.randomInt, [lower, upper, boolConstant(closed, at: at)], .int, at: at)
        let statements: [Stmt] = [
            .declare(range, value),
            .assign(target: Expr(.variable(result), type: .int, position: at), value: pick, position: at),
        ]
        return Expr(.viewStatements(statements, result: result), type: .int, position: at)
    }

    func numberTypeStaticProperty(_ typeName: String, _ name: String, at: Int32) -> Expr? {
        switch (typeName, name) {
        case ("Double", "pi"), ("CGFloat", "pi") where importsSwiftUI: Expr(.floatLiteral(Double.pi), type: .double, position: at)
        case ("CGFloat", "infinity") where importsSwiftUI: Expr(.floatLiteral(Double.infinity), type: .double, position: at)
        case ("CGFloat", "zero") where importsSwiftUI: Expr(.floatLiteral(0), type: .double, position: at)
        case ("Double", "nan"): Expr(.floatLiteral(Double.nan), type: .double, position: at)
        case ("Double", "infinity"): Expr(.floatLiteral(Double.infinity), type: .double, position: at)
        case ("Int", "max"): integerConstant(Int.max, at: at)
        case ("Int", "min"): integerConstant(Int.min, at: at)
        default: nil
        }
    }

    func mathFunction(_ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        if let function = unaryMathFunctions[name] {
            return try unaryMath(name, function, callArguments, at: at)
        }
        if let function = binaryMathFunctions[name] {
            return try binaryMath(name, function, callArguments, at: at)
        }
        switch name {
        case "pow":
            try requireFoundation("function pow", at: at)
            guard callArguments.items.count == 2, callArguments.items.allSatisfy({ $0.label == nil }) else {
                throw failure(.wrongArguments, at: at, item: "pow takes two unlabeled arguments")
            }
            let base = try expression(callArguments.items[0].value)
            if solver.isIntegerLiteralVariable(base.type) || solver.shallow(base.type) == .int {
                throw failure(
                    .unsupportedSyntax,
                    at: at,
                    item: "pow with an integer base, which Swift computes as a Decimal",
                    alternative: "write the base as a Double, as in pow(2.0, 3.0)"
                )
            }
            let exponentSyntax = callArguments.items[1].value
            let exponent = try expression(exponentSyntax)
            let exponentIsInteger = solver.isIntegerLiteralVariable(exponent.type) || solver.shallow(exponent.type) == .int
            if exponentIsInteger, solver.isLiteralVariable(base.type) {
                throw failure(
                    .ambiguous,
                    at: at,
                    item: "pow with a literal base and an integer exponent, which Swift finds ambiguous with the Decimal overload",
                    alternative: "write the exponent as a Double, as in pow(2.0, 3.0)"
                )
            }
            let first = try coerceResolved(base, to: .double, at: at)
            let second = try coerce(exponent, to: .double, syntax: exponentSyntax)
            return library(.power, [first, second], .double, at: at)
        case "swap":
            return try swapCall(callArguments, at: at)
        default:
            return nil
        }
    }

    private func unaryMath(_ name: String, _ function: MathFunction, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        try requireFoundation("function \(name)", at: at)
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil else {
            throw failure(.wrongArguments, at: at, item: "\(name) takes one unlabeled argument")
        }
        let raw = try expression(argument.value, expected: function.isAmbiguousForIntegerLiterals ? nil : .double)
        if function.isAmbiguousForIntegerLiterals, lacksOverloadType(raw.type) {
            throw ambiguousIntegerLiteral(name, at: at)
        }
        let value = try coerce(raw, to: .double, syntax: argument.value)
        return mathCall(function.operation, [value], at: at)
    }

    private func binaryMath(_ name: String, _ function: MathFunction, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        try requireFoundation("function \(name)", at: at)
        guard callArguments.items.count == 2, callArguments.items.allSatisfy({ $0.label == nil }) else {
            throw failure(.wrongArguments, at: at, item: "\(name) takes two unlabeled arguments")
        }
        let expected: TypeRef? = function.isAmbiguousForIntegerLiterals ? nil : .double
        let first = try expression(callArguments.items[0].value, expected: expected)
        let second = try expression(callArguments.items[1].value, expected: expected)
        if function.isAmbiguousForIntegerLiterals, lacksOverloadType(first.type), lacksOverloadType(second.type) {
            throw ambiguousIntegerLiteral(name, at: at)
        }
        let operands = [
            try coerce(first, to: .double, syntax: callArguments.items[0].value),
            try coerce(second, to: .double, syntax: callArguments.items[1].value),
        ]
        return mathCall(function.operation, operands, at: at)
    }

    private func lacksOverloadType(_ type: TypeRef) -> Bool {
        solver.isIntegerLiteralVariable(type) || (solver.isUnresolved(type) && !solver.isLiteralVariable(type))
    }

    private func ambiguousIntegerLiteral(_ name: String, at: Int32) -> ResolveAbort {
        failure(
            .ambiguous,
            at: at,
            item: "\(name) of a value with no type yet, such as an integer literal or an untyped closure parameter, which Swift finds ambiguous between its Float, Double and CGFloat overloads",
            alternative: "write a literal as a Double, as in 1.0, or declare the parameter as a Double"
        )
    }

    private func mathCall(_ operation: MathOperation, _ operands: [Expr], at: Int32) -> Expr {
        switch operation {
        case .library(let function):
            return library(function, operands, .double, at: at)
        case .rounding(let rule):
            return library(.rounded, operands + [integerConstant(rule.rawValue, at: at)], .double, at: at)
        case .absolute:
            return Expr(.builtin(.absolute, operands), type: .double, position: at)
        }
    }

    private func swapCall(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 2, callArguments.items.allSatisfy({ $0.label == nil }),
              let first = callArguments.items[0].value.as(InOutExprSyntax.self),
              let second = callArguments.items[1].value.as(InOutExprSyntax.self) else {
            throw failure(.wrongArguments, at: at, item: "swap takes two arguments written with &")
        }
        if text(of: first.expression) == text(of: second.expression) {
            throw failure(.overlappingAccess, at: at, item: "swap of \(text(of: first.expression)) with itself")
        }
        let left = try expression(first.expression)
        let right = try coerce(try expression(second.expression, expected: left.type), to: left.type, syntax: second.expression)
        for (place, syntax) in [(left, first.expression), (right, second.expression)] {
            guard isPlainPlace(place) else {
                throw failure(.unsupportedSyntax, at: position(of: syntax), item: "swap of \(text(of: syntax))", alternative: "swap two variables or fields; use swapAt for array elements")
            }
            try requireMutable(place, at: position(of: syntax), item: "swap of an immutable value")
            if let field = observedField(onPathTo: place) {
                throw failure(
                    .unsupportedSyntax,
                    at: position(of: syntax),
                    item: "swap of \(text(of: syntax)) through \(field.name), which has willSet or didSet, whose observers would run while Swift still holds the other place",
                    alternative: "swap through a temporary: let held = first; first = second; second = held"
                )
            }
        }
        if let root = left.rootVariable, root === right.rootVariable {
            throw failure(.overlappingAccess, at: at, item: "swap of two parts of \(root.name)", alternative: "use swapAt for array elements")
        }
        let held = Variable(name: "", isMutable: false, type: left.type, owner: currentFunction)
        let done = Variable(name: "", isMutable: true, type: .void, owner: currentFunction)
        let statements: [Stmt] = [
            .declare(held, left),
            .assign(target: left, value: right, position: at),
            .assign(target: right, value: Expr(.variable(held), type: left.type, position: at), position: at),
        ]
        return Expr(.viewStatements(statements, result: done), type: .void, position: at)
    }
}

private enum MathOperation {
    case library(LibraryFunction)
    case rounding(RoundingRuleCode)
    case absolute
}

private struct MathFunction {
    let operation: MathOperation
    let isAmbiguousForIntegerLiterals: Bool

    init(_ function: LibraryFunction, ambiguous: Bool = true) {
        operation = .library(function)
        isAmbiguousForIntegerLiterals = ambiguous
    }

    init(_ operation: MathOperation) {
        self.operation = operation
        isAmbiguousForIntegerLiterals = false
    }
}

private let unaryMathFunctions: [String: MathFunction] = [
    "sqrt": MathFunction(.squareRoot, ambiguous: false), "floor": MathFunction(.floor, ambiguous: false),
    "ceil": MathFunction(.ceil, ambiguous: false), "round": MathFunction(.rounding(.toNearestOrAwayFromZero)),
    "trunc": MathFunction(.rounding(.towardZero)), "fabs": MathFunction(.absolute),
    "sin": MathFunction(.sine), "cos": MathFunction(.cosine), "tan": MathFunction(.tangent), "asin": MathFunction(.arcSine),
    "acos": MathFunction(.arcCosine), "atan": MathFunction(.arcTangent), "sinh": MathFunction(.hyperbolicSine),
    "cosh": MathFunction(.hyperbolicCosine), "tanh": MathFunction(.hyperbolicTangent), "log": MathFunction(.naturalLogarithm),
    "log2": MathFunction(.binaryLogarithm), "log10": MathFunction(.decimalLogarithm), "exp": MathFunction(.exponential),
    "exp2": MathFunction(.binaryExponential), "cbrt": MathFunction(.cubeRoot),
]

private let binaryMathFunctions: [String: MathFunction] = [
    "atan2": MathFunction(.arcTangent2), "fmod": MathFunction(.floatingModulo, ambiguous: false), "hypot": MathFunction(.hypotenuse),
]
