public final class Variable {
    public let name: String
    public let isMutable: Bool
    public var type: TypeRef
    public unowned let owner: FunctionDecl
    public var isCaptured = false
    public var isBoxed = false
    public var isGlobal = false
    public var isFileScope = false
    public var localFunction: FunctionDecl?

    public init(name: String, isMutable: Bool, type: TypeRef, owner: FunctionDecl) {
        self.name = name
        self.isMutable = isMutable
        self.type = type
        self.owner = owner
    }
}

public struct Parameter {
    public let label: String?
    public let variable: Variable
    public let defaultValue: Expr?

    public init(label: String?, variable: Variable, defaultValue: Expr?) {
        self.label = label
        self.variable = variable
        self.defaultValue = defaultValue
    }
}

public final class FunctionDecl {
    public let name: String
    public let position: Int32
    public var parameters: [Parameter] = []
    public var result: TypeRef = .void
    public var body: [Stmt] = []
    public var selfVariable: Variable?
    public var isMutating = false
    public var inoutParameter: Int?
    public var captures: [Variable] = []
    public var parent: FunctionDecl?
    public var isStaticallyCallable = false
    public var delegatesInitialization = false
    public var selfReference: Variable?
    public var isPrivate = false
    public var isBelowInternalAccess = false
    public var isPublic = false
    public var isThrowing = false
    public var isAsync = false
    public var deferCount = 0
    public var deferredStatementCount = 0
    public var observedField: StructField?
    public var initializingWrites: Set<ObjectIdentifier> = []

    public init(name: String, position: Int32) {
        self.name = name
        self.position = position
    }

    public var functionType: TypeRef {
        .function(parameters: parameters.map(\.variable.type), result: result)
    }
}

public enum ArithmeticOperator: Sendable {
    case add
    case subtract
    case multiply
    case divide
    case remainder
}

public enum ComparisonOperator: Sendable {
    case equal
    case notEqual
    case less
    case lessOrEqual
    case greater
    case greaterOrEqual
}

public enum Builtin {
    case print
    case numericConversion
    case stringConversion
    case absolute
    case minimum
    case maximum
    case arrayCount
    case arrayIsEmpty
    case arrayAppend
    case arrayRemoveLast
    case arrayInsert
    case arrayRemoveAt
    case arrayRemoveAll
    case boolToggle
    case arrayFirst
    case arrayLast
    case arrayContains
    case stringCount
    case stringIsEmpty
    case stringUppercased
    case stringLowercased
    case stringHasPrefix
    case stringHasSuffix
    case uuidRandom
    case uuidString
    case uuidParse
    case trapIfContainersNestTooDeeply
    case trapIfNavigationWouldReorder
    case trapIfNavigationTooDeep
    case trapIfNavigationDidNotSettle
    case taskSleep
    case library(LibraryFunction)
}

public indirect enum ExprKind {
    case integerLiteral(Int?, Double)
    case floatLiteral(Double)
    case boolLiteral(Bool)
    case stringLiteral(String)
    case nilLiteral
    case interpolation([Expr])
    case variable(Variable)
    case field(Expr, Int)
    case structInit(StructDecl, [Expr])
    case enumCase(EnumDecl, Int, [Expr])
    case call(FunctionDecl, [Expr])
    case mutatingCall(FunctionDecl, target: Expr, [Expr])
    case localCall(Variable, FunctionDecl, [Expr])
    case closureCall(Expr, [Expr])
    case closure(FunctionDecl)
    case functionReference(FunctionDecl)
    case builtin(Builtin, [Expr])
    case arithmetic(ArithmeticOperator, Expr, Expr)
    case comparison(ComparisonOperator, Expr, Expr)
    case isNil(Expr, negated: Bool)
    case negate(Expr)
    case logicalNot(Expr)
    case logicalAnd(Expr, Expr)
    case logicalOr(Expr, Expr)
    case ternary(Expr, Expr, Expr)
    case nilCoalesce(Expr, Expr)
    case optionalFallback(Expr, Expr)
    case forceUnwrap(Expr)
    case optionalWrap(Expr)
    case optionalChain(base: Expr, binding: Variable, body: Expr)
    case arrayLiteral([Expr])
    case subscriptGet(Expr, Expr)
    case fieldDefault(StructField)
    case defaultArgument(Expr)
    case view(api: Int, arguments: [Expr?])
    case stateValue(Expr)
    case bindingValue(Expr)
    case projection(Expr, [ProjectionStep])
    case constantBinding(Expr)
    case stateSlot(index: Int, defaultValue: Expr, declared: DeclaredState? = nil)
    case viewScope(site: Int, Expr)
    case keyedViewScope(key: Expr, Expr)
    case forEachViews(element: Variable, source: ForEachSource, id: Expr, idKind: Int, body: [Expr])
    case lazyForEachViews(LazyRows)
    case lazyRow(LazyRows)
    case viewStatements([Stmt], result: Variable)
    case checkedCall(Expr, failed: Expr)
    case optionalTry(Expr, recover: Stmt)
    case forcedTry(Expr)
}

public enum ProjectionStep {
    case field(Int)
    case index(Expr)
}

public final class LazyRows {
    public let element: Variable
    public let source: ForEachSource
    public let id: Expr
    public let idKind: Int
    public let body: [Expr]
    public let site: Int
    public let held: Variable
    public let builder: FunctionDecl
    public let index: Variable
    public let isListRow: Bool
    public var comparedCaptures: [Variable] = []

    public init(
        element: Variable, source: ForEachSource, id: Expr, idKind: Int, body: [Expr], site: Int, held: Variable, builder: FunctionDecl, index: Variable,
        isListRow: Bool = false
    ) {
        self.element = element
        self.source = source
        self.id = id
        self.idKind = idKind
        self.body = body
        self.site = site
        self.held = held
        self.builder = builder
        self.index = index
        self.isListRow = isListRow
    }
}

public enum ForEachSource {
    case array(Expr)
    case range(lower: Expr, upper: Expr, inclusive: Bool)

    public var expressions: [Expr] {
        switch self {
        case .array(let value): [value]
        case .range(let lower, let upper, _): [lower, upper]
        }
    }
}

public final class Expr {
    public var kind: ExprKind
    public var type: TypeRef
    public let position: Int32

    public init(_ kind: ExprKind, type: TypeRef, position: Int32) {
        self.kind = kind
        self.type = type
        self.position = position
    }
}

public enum Condition {
    case boolean(Expr)
    case optionalBinding(Variable, Expr)
    case pattern(Pattern, Expr)
}

public enum Pattern {
    case wildcard
    case binding(Variable)
    case value(Expr)
    case range(lower: Expr, upper: Expr, inclusive: Bool)
    case enumCase(Int, [Pattern])
    indirect case optionalSome(Pattern)
    case optionalNone
}

public struct SwitchCase {
    public let patterns: [Pattern]
    public let guardCondition: Expr?
    public let body: [Stmt]

    public init(patterns: [Pattern], guardCondition: Expr?, body: [Stmt]) {
        self.patterns = patterns
        self.guardCondition = guardCondition
        self.body = body
    }
}

public final class JumpTarget {
    public init() {}
}

public enum Stmt {
    case expression(Expr)
    case declare(Variable, Expr)
    case assign(target: Expr, value: Expr, position: Int32)
    case delegateInitialization(target: Expr, value: Expr, position: Int32)
    case compoundAssign(ArithmeticOperator, target: Expr, value: Expr, position: Int32)
    case ifElse([Condition], then: [Stmt], otherwise: [Stmt])
    case guardElse([Condition], otherwise: [Stmt])
    case whileLoop([Condition], body: [Stmt], target: JumpTarget)
    case repeatWhile(body: [Stmt], condition: Expr, target: JumpTarget)
    case forRange(Variable, lower: Expr, upper: Expr, inclusive: Bool, body: [Stmt], target: JumpTarget, position: Int32)
    case forArray(Variable, array: Expr, body: [Stmt], target: JumpTarget)
    case switchOver(Expr, [SwitchCase], target: JumpTarget)
    case breakTo(JumpTarget)
    case continueTo(JumpTarget)
    case returnValue(Expr?, position: Int32)
    case block([Stmt])
    case localFunction(Variable, FunctionDecl)
    case optionalChained(base: Expr, binding: Variable, body: [Stmt])
    indirect case throwError(Stmt)
    case doCatch(body: [Stmt], dispatch: [Stmt])
}

public struct ResolvedProgram {
    public let main: FunctionDecl
    public let functions: [FunctionDecl]
    public let typeBindings: [TypeRef?]
    public let rootView: FunctionDecl?
    public let actionInvoker: FunctionDecl?
    public let rootSetup: FunctionDecl?
    public let taskInvoker: FunctionDecl?
    public let shapeInvoker: FunctionDecl?
    public let canvasInvoker: FunctionDecl?
    public let lazyRowInvoker: FunctionDecl?
    public let lazyRowRestoredGlobals: [Variable]
    public let buttonAPIs: Set<Int>
    public let costlyViewAPIs: Set<Int>
    public let formRowGroupAPIs: Set<Int>
    public let unavailableViewAPIs: Set<Int>
    public let errorRegisters: (flag: Variable, value: Variable)?
    public var listEditOffsets: Variable?

    public init(
        main: FunctionDecl,
        functions: [FunctionDecl],
        typeBindings: [TypeRef?],
        rootView: FunctionDecl?,
        actionInvoker: FunctionDecl?,
        rootSetup: FunctionDecl?,
        taskInvoker: FunctionDecl? = nil,
        shapeInvoker: FunctionDecl? = nil,
        canvasInvoker: FunctionDecl? = nil,
        lazyRowInvoker: FunctionDecl? = nil,
        lazyRowRestoredGlobals: [Variable] = [],
        buttonAPIs: Set<Int>,
        costlyViewAPIs: Set<Int> = [],
        formRowGroupAPIs: Set<Int> = [],
        unavailableViewAPIs: Set<Int> = [],
        errorRegisters: (flag: Variable, value: Variable)? = nil
    ) {
        self.main = main
        self.functions = functions
        self.typeBindings = typeBindings
        self.rootView = rootView
        self.actionInvoker = actionInvoker
        self.rootSetup = rootSetup
        self.taskInvoker = taskInvoker
        self.shapeInvoker = shapeInvoker
        self.canvasInvoker = canvasInvoker
        self.lazyRowInvoker = lazyRowInvoker
        self.lazyRowRestoredGlobals = lazyRowRestoredGlobals
        self.buttonAPIs = buttonAPIs
        self.costlyViewAPIs = costlyViewAPIs
        self.formRowGroupAPIs = formRowGroupAPIs
        self.unavailableViewAPIs = unavailableViewAPIs
        self.errorRegisters = errorRegisters
    }

    public func resolved(_ type: TypeRef) -> TypeRef {
        switch type {
        case .variable(let variable):
            guard let bound = typeBindings[variable.index] else { return .void }
            return resolved(bound)
        case .array(let element):
            return .array(resolved(element))
        case .optional(let wrapped):
            return .optional(resolved(wrapped))
        case .stateBox(let value):
            return .stateBox(resolved(value))
        case .sequence(let kind, let element):
            return .sequence(kind, resolved(element))
        case .function(let parameters, let result):
            return .function(parameters: parameters.map(resolved), result: resolved(result))
        default:
            return type
        }
    }
}
