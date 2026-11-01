import EngineDiagnostics
import EngineIR
import EngineParse
import SwiftSyntax

struct ResolveAbort: Error {}

public struct Resolution {
    public let program: ResolvedProgram?
    public let diagnostics: [Diagnostic]
}

public func resolve(_ parsed: ParsedSource) -> Resolution {
    let resolver = Resolver(map: parsed.map)
    let program = resolver.run(parsed.tree)
    let diagnostics = resolver.diagnostics.sorted { ($0.line, $0.column) < ($1.line, $1.column) }
    return Resolution(program: diagnostics.isEmpty ? program : nil, diagnostics: diagnostics)
}

final class NominalMembers {
    var methods: [String: [FunctionDecl]] = [:]
    var computed: [String: FunctionDecl] = [:]
    var initializers: [FunctionDecl] = []
    var hasExplicitInitializer = false
}

final class Scope {
    let parent: Scope?
    var variables: [String: Variable] = [:]
    var selfVariable: Variable?

    init(parent: Scope?) {
        self.parent = parent
    }
}

enum NameLookup {
    case variable(Variable)
    case selfMember(Variable, TypeRef)
}

struct DeferredBody {
    let run: () -> Void
}

enum DeferredCheck {
    case arithmetic(TypeRef, operatorName: String, position: Int32)
    case comparable(TypeRef, operatorName: String, position: Int32)
    case describable(TypeRef, position: Int32)
    case numericArgument(TypeRef, item: String, position: Int32)
    case containable(TypeRef, position: Int32)
    case equatable(TypeRef, operatorName: String, position: Int32)
    case inferred(TypeRef, item: String, position: Int32)
}

struct PendingFieldDefault {
    let field: StructField
    let value: ExprSyntax
}

struct LabeledJump {
    let label: String?
    let target: JumpTarget
    let isLoop: Bool
}

final class OptionalChainContext {
    var links: [(base: Expr, binding: Variable)] = []
}

final class Resolver {
    let map: SourceMap
    let solver = TypeSolver()
    var diagnostics: [Diagnostic] = []

    var structs: [String: StructDecl] = [:]
    var enums: [String: EnumDecl] = [:]
    var members: [ObjectIdentifier: NominalMembers] = [:]
    var globalFunctions: [String: [FunctionDecl]] = [:]
    var allFunctions: [FunctionDecl] = []

    let main: FunctionDecl
    let mainScope = Scope(parent: nil)
    var scope: Scope
    var currentFunction: FunctionDecl
    var jumps: [LabeledJump] = []
    var chain: OptionalChainContext?
    var deferredChecks: [DeferredCheck] = []
    var deferredBodies: [DeferredBody] = []
    var initializerSelf: Variable?
    var pendingInitializerFields: Set<String> = []
    var isResolvingAssignmentTarget = false
    var pendingFieldDefaults: [PendingFieldDefault] = []
    var chainBases: [ObjectIdentifier: Expr] = [:]
    var speculationBudget = 4096
    var expressionDepth = 0
    var pendingLabel: String?

    init(map: SourceMap) {
        self.map = map
        main = FunctionDecl(name: "main", position: 0)
        scope = mainScope
        currentFunction = main
        allFunctions.append(main)
    }

    func run(_ tree: SourceFileSyntax) -> ResolvedProgram? {
        collectDeclarations(tree)
        main.body = statements(tree.statements, isTopLevel: true)
        var index = 0
        while index < deferredBodies.count {
            deferredBodies[index].run()
            index += 1
        }
        return ResolvedProgram(main: main, functions: allFunctions, typeBindings: solver.bindings)
    }

    func report(_ code: DiagnosticCode, at position: Int32, item: String, alternative: String? = nil) {
        diagnostics.append(
            Diagnostic(code: code, position: map.position(atUTF8Offset: position), item: item, alternative: alternative)
        )
    }

    func failure(_ code: DiagnosticCode, at position: Int32, item: String, alternative: String? = nil) -> ResolveAbort {
        report(code, at: position, item: item, alternative: alternative)
        return ResolveAbort()
    }

    func position(of node: some SyntaxProtocol) -> Int32 {
        Int32(node.positionAfterSkippingLeadingTrivia.utf8Offset)
    }

    func text(of node: some SyntaxProtocol) -> String {
        node.trimmedDescription
    }

    func withScope<T>(_ body: () throws -> T) rethrows -> T {
        let outer = scope
        scope = Scope(parent: outer)
        defer { scope = outer }
        return try body()
    }

    func declare(_ variable: Variable, at position: Int32) {
        if scope.variables[variable.name] != nil, variable.name != "_" {
            report(.ambiguous, at: position, item: "invalid redeclaration of '\(variable.name)'")
        }
        variable.isFileScope = scope === mainScope
        scope.variables[variable.name] = variable
    }

    func lookup(_ name: String) -> NameLookup? {
        var current: Scope? = scope
        while let candidate = current {
            if let variable = candidate.variables[name] {
                return .variable(variable)
            }
            if let selfVariable = candidate.selfVariable, hasMember(name, on: selfVariable.type) {
                return .selfMember(selfVariable, selfVariable.type)
            }
            current = candidate.parent
        }
        return nil
    }

    func hasMember(_ name: String, on type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .structure(let declaration):
            if declaration.fields.contains(where: { $0.name == name }) { return true }
            guard let table = members[ObjectIdentifier(declaration)] else { return false }
            return table.methods[name] != nil || table.computed[name] != nil
        case .enumeration(let declaration):
            guard let table = members[ObjectIdentifier(declaration)] else { return false }
            return table.methods[name] != nil || table.computed[name] != nil
        default:
            return false
        }
    }

    func membersTable(of type: TypeRef) -> NominalMembers? {
        switch solver.shallow(type) {
        case .structure(let declaration): members[ObjectIdentifier(declaration)]
        case .enumeration(let declaration): members[ObjectIdentifier(declaration)]
        default: nil
        }
    }

    func recordUse(of variable: Variable) {
        guard variable.owner !== currentFunction else { return }
        if variable.isFileScope {
            variable.isGlobal = true
            return
        }
        if variable.name == "self", variable.isMutable {
            report(.unsupportedSyntax, at: currentFunction.position, item: "closure capturing mutating self")
            return
        }
        variable.isCaptured = true
        if variable.isMutable {
            variable.isBoxed = true
        }
        var function: FunctionDecl? = currentFunction
        while let current = function, current !== variable.owner {
            if !current.captures.contains(where: { $0 === variable }) {
                current.captures.append(variable)
            }
            function = current.parent
        }
    }

    func finishStatement(typeVariablesFrom start: Int) {
        solver.applyLiteralDefaults(from: start)
        let checks = deferredChecks
        deferredChecks = []
        for check in checks {
            run(check)
        }
    }

    private func run(_ check: DeferredCheck) {
        switch check {
        case .arithmetic(let type, let name, let position):
            let resolved = solver.shallow(type)
            let isValid = resolved == .int || resolved == .double || (name == "+" && resolved == .string)
            if !isValid && !solver.isPoisoned(type) {
                report(.typeMismatch, at: position, item: "'\(name)' cannot be applied to \(solver.describe(type))")
            }
        case .comparable(let type, let name, let position):
            let resolved = solver.shallow(type)
            let isEquality = name == "==" || name == "!="
            var isValid = resolved == .int || resolved == .double || resolved == .string
            if isEquality {
                if resolved == .bool { isValid = true }
                if case .enumeration(let declaration) = resolved, !declaration.hasPayloads { isValid = true }
            }
            if !isValid && !solver.isPoisoned(type) {
                report(.typeMismatch, at: position, item: "'\(name)' cannot be applied to \(solver.describe(type))")
            }
        case .describable(let type, let position):
            if !isDescribable(type) && !solver.isPoisoned(type) {
                report(
                    .unsupportedType,
                    at: position,
                    item: "printing \(solver.describe(type))",
                    alternative: "print its fields"
                )
            }
        case .numericArgument(let type, let item, let position):
            let resolved = solver.shallow(type)
            if resolved != .int && resolved != .double && !solver.isPoisoned(type) {
                report(.typeMismatch, at: position, item: "\(item) requires Int or Double, got \(solver.describe(type))")
            }
        case .containable(let type, let position):
            if !isEquatable(type) && !solver.isPoisoned(type) {
                report(.unsupportedMember, at: position, item: "contains on [\(solver.describe(type))]")
            }
        case .equatable(let type, let name, let position):
            if !isEquatable(type) && !solver.isPoisoned(type) {
                report(.typeMismatch, at: position, item: "'\(name)' cannot be applied to \(solver.describe(type))")
            }
        case .inferred(let type, let item, let position):
            if solver.isUnresolved(type) && !solver.isPoisoned(type) {
                report(.ambiguous, at: position, item: "cannot infer the type of \(item)")
            }
        }
    }

    private func isEquatable(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .bool, .string: true
        case .optional(let wrapped): isEquatable(wrapped)
        case .enumeration(let declaration): !declaration.hasPayloads
        default: false
        }
    }

    private func isDescribable(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .bool, .string: true
        case .array(let element): isDescribable(element)
        case .optional(let wrapped): isDescribable(wrapped)
        default: false
        }
    }
}
