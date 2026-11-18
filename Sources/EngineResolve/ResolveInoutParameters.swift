import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let inoutParameterAlternative = "declare the inout parameter on a top-level function or a non-mutating method, with no other inout parameter, or return the changed value"

enum InoutParameterPolicy {
    case allowed
    case rejected(String)
}

extension Resolver {
    func inoutParameterBase(_ type: TypeSyntax) -> TypeSyntax? {
        guard let attributed = type.as(AttributedTypeSyntax.self), attributed.attributes.isEmpty, attributed.specifiers.count == 1,
              attributed.specifiers.first.map({ text(of: $0) == "inout" }) == true else { return nil }
        return attributed.baseType
    }

    func inoutParameterPolicy(_ node: FunctionDeclSyntax, owner: TypeRef?, isStatic: Bool, returnsView: Bool, isSpecialized: Bool, isAsync: Bool) -> InoutParameterPolicy {
        if isSpecialized { return .rejected("inout parameter of a generic function") }
        if isStatic { return .rejected("inout parameter of a static method") }
        if isMutating(node.modifiers) { return .rejected("inout parameter of a mutating method") }
        if returnsView { return .rejected("inout parameter of a function that returns a view") }
        if isAsync { return .rejected("inout parameter of an async function") }
        return .allowed
    }

    func declareInoutParameter(of function: FunctionDecl, _ parameter: FunctionParameterSyntax, policy: InoutParameterPolicy) {
        let at = position(of: parameter)
        if case .rejected(let item) = policy {
            report(.unsupportedSyntax, at: at, item: item, alternative: inoutParameterAlternative)
            return
        }
        if function.inoutParameter != nil {
            report(.unsupportedSyntax, at: at, item: "a second inout parameter", alternative: inoutParameterAlternative)
            return
        }
        if let value = parameter.defaultValue {
            report(.unsupportedSyntax, at: position(of: value), item: "default value of an inout parameter")
            return
        }
        function.inoutParameter = function.parameters.count
    }

    func inoutArgumentPlace(_ argument: CallArgument, of function: FunctionDecl, type: TypeRef) throws -> Expr {
        guard let reference = argument.value.as(InOutExprSyntax.self) else {
            throw failure(
                .typeMismatch,
                at: argument.position,
                item: "passing a value to the inout parameter of \(function.name) without '&'",
                alternative: "write &\(text(of: argument.value))"
            )
        }
        let root = reference.expression
        let context = OptionalChainContext(root: root)
        chain = context
        resolvingAssignmentTarget = true
        let resolvedPlace = Result { try expression(root) }
        resolvingAssignmentTarget = false
        chain = nil
        let place = try resolvedPlace.get()
        guard context.links.isEmpty else {
            throw failure(.unsupportedSyntax, at: position(of: root), item: "an optional chain passed as inout", alternative: "unwrap it first with if let and pass a variable")
        }
        guard solver.unify(place.type, type) else {
            throw failure(.typeMismatch, at: position(of: root), item: "&\(text(of: root)) of type \(solver.describe(place.type)) where \(solver.describe(type)) is expected")
        }
        if dictionaryReads[ObjectIdentifier(place)].map({ $0.defaultValue == nil }) == true {
            throw failure(.unsupportedSyntax, at: position(of: root), item: "a dictionary value passed as inout through its optional", alternative: "pass &dict[key, default: value]")
        }
        if dictionaryReads[ObjectIdentifier(place)] == nil {
            try requireMutable(place, at: position(of: root), item: text(of: root))
        }
        return place
    }

    func inoutFunctionCall(_ function: FunctionDecl, base: Expr?, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard let index = function.inoutParameter else {
            throw failure(.unsupportedSyntax, at: at, item: "call to \(function.name)")
        }
        let values = try applied(function, callArguments, at: at)
        let place = values[index]
        var others = values
        others.remove(at: index)
        try rejectCapturesOfInoutRoot(place, in: others + (base.map { [$0] } ?? []), at: at)
        let locals = LoopLocals(resolver: self, at: at)
        var statements: [Stmt] = []
        var receiver: [Expr] = []
        let argumentsRunBeforeTheCall = index > 0 || dictionaryReads[ObjectIdentifier(place)] != nil
        if let base {
            if case .variable = base.kind, case .variable = place.kind, !argumentsRunBeforeTheCall {
                receiver = [base]
            } else {
                let held = locals.variable("$receiver", base.type, mutable: false)
                statements.append(.declare(held, base))
                receiver = [locals.read(held)]
            }
        }
        let result = locals.variable("$result", function.result)
        let earlier = values[..<index].map { value -> Expr in
            let held = locals.variable("$argument", value.type, mutable: false)
            statements.append(.declare(held, value))
            return locals.read(held)
        }
        let later = Array(values[(index + 1)...])
        if let rewritten = try dictionaryElementPlace(place, at: at) {
            statements += rewritten.keyStatements
            var heldLater: [Expr] = []
            for value in later {
                let held = locals.variable("$argument", value.type, mutable: false)
                statements.append(.declare(held, value))
                heldLater.append(locals.read(held))
            }
            statements += rewritten.insertion
            let call = Expr(.mutatingCall(function, target: rewritten.place, receiver + earlier + heldLater), type: function.result, position: at)
            statements.append(locals.assign(result, call))
            return locals.value(statements, result: result)
        }
        let call = Expr(.mutatingCall(function, target: place, receiver + earlier + later), type: function.result, position: at)
        guard !statements.isEmpty else { return call }
        statements.append(locals.assign(result, call))
        return locals.value(statements, result: result)
    }

    private func rejectCapturesOfInoutRoot(_ place: Expr, in expressions: [Expr], at: Int32) throws {
        guard let root = place.rootVariable else { return }
        for expression in expressions where capturesVariable(root, in: expression) {
            throw failure(
                .overlappingAccess,
                at: at,
                item: "overlapping accesses to '\(root.name)', but modification requires exclusive access",
                alternative: "copy '\(root.name)' into a local variable"
            )
        }
    }

    private func capturesVariable(_ variable: Variable, in expression: Expr) -> Bool {
        switch expression.kind {
        case .closure(let function), .functionReference(let function):
            if function.captures.contains(where: { $0 === variable }) { return true }
        default:
            break
        }
        return expression.children.contains { capturesVariable(variable, in: $0) }
    }

    func rejectInoutFunctionValue(_ function: FunctionDecl, at: Int32) throws {
        guard function.inoutParameter != nil else { return }
        throw failure(.unsupportedSyntax, at: at, item: "function \(function.name) with an inout parameter used as a value", alternative: "call it directly with &value")
    }

    func finishInoutFunctions() {
        for function in allFunctions {
            guard let index = function.inoutParameter, index < function.parameters.count else { continue }
            let parameter = function.parameters[index]
            if let capture = capturingFunction(of: parameter.variable, in: function.body) {
                report(
                    .unsupportedSyntax,
                    at: capture.position,
                    item: "a closure or local function that captures the inout parameter \(parameter.variable.name)",
                    alternative: "change \(parameter.variable.name) in a for loop, or copy it into a local var, change that, and assign it back"
                )
                continue
            }
            function.parameters.remove(at: index)
            if let receiver = function.selfVariable {
                function.parameters.insert(Parameter(label: nil, variable: receiver, defaultValue: nil), at: 0)
            }
            function.selfVariable = parameter.variable
            function.isMutating = true
        }
    }

    private func capturingFunction(of variable: Variable, in body: [Stmt]) -> FunctionDecl? {
        for statement in body {
            if case .localFunction(_, let function) = statement, function.captures.contains(where: { $0 === variable }) {
                return function
            }
            for nested in nestedBodies(of: statement) {
                if let found = capturingFunction(of: variable, in: nested) { return found }
            }
            for expression in statement.expressions {
                if let found = capturingClosure(of: variable, in: expression) { return found }
            }
        }
        return nil
    }

    private func nestedBodies(of statement: Stmt) -> [[Stmt]] {
        switch statement {
        case .ifElse(_, let then, let otherwise): [then, otherwise]
        case .guardElse(_, let otherwise): [otherwise]
        case .whileLoop(_, let body, _), .repeatWhile(let body, _, _), .forRange(_, _, _, _, let body, _, _), .forArray(_, _, let body, _),
             .block(let body), .optionalChained(_, _, let body):
            [body]
        case .switchOver(_, let cases, _): cases.map(\.body)
        case .doCatch(let body, let dispatch): [body, dispatch]
        case .throwError(let inner): [[inner]]
        case .expression, .declare, .assign, .delegateInitialization, .compoundAssign, .breakTo, .continueTo, .returnValue, .localFunction: []
        }
    }

    private func capturingClosure(of variable: Variable, in expression: Expr) -> FunctionDecl? {
        if case .closure(let function) = expression.kind, function.captures.contains(where: { $0 === variable }) {
            return function
        }
        for child in expression.children {
            if let found = capturingClosure(of: variable, in: child) { return found }
        }
        return nil
    }
}
