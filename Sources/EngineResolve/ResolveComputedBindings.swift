import EngineDiagnostics
import EngineIR
import SwiftSyntax

let computedBindingAPI = -38

let projectedSetterAlternative = "pass $value.name straight to a control such as TextField, Toggle, Slider or Stepper, or to a presentation's isPresented: or item:, or observe the value with .onChange(of:)"
let computedBindingAlternative = "pass Binding(get:set:) straight to a control's binding or to a presentation's isPresented: or item:, or bind to @State with $name"

struct ComputedBindingParts {
    let box: Variable
    let commit: Variable
    let read: () -> Variable
}

extension Resolver {
    func computedBindingSyntax(_ syntax: ExprSyntax) -> FunctionCallExprSyntax? {
        guard importsSwiftUI, let call = syntax.as(FunctionCallExprSyntax.self),
              let callee = call.calledExpression.as(DeclReferenceExprSyntax.self), callee.baseName.text == "Binding",
              isUnshadowedTypeName("Binding"),
              call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty,
              call.arguments.map({ $0.label?.text }) == ["get", "set"] else {
            return nil
        }
        return call
    }

    func computedBindingArguments(of call: FunctionCallExprSyntax, labels: Set<String>? = nil) -> [ExprSyntax] {
        call.arguments.compactMap { argument in
            if let labels, !labels.contains(argument.label?.text ?? "") { return nil }
            if let binding = computedBindingSyntax(argument.expression) { return ExprSyntax(binding) }
            return setterProjectionSyntax(argument.expression).map(ExprSyntax.init)
        }
    }

    func computedBindingSubstitute(_ syntax: ExprSyntax) -> Expr? {
        guard !computedBindingSubstitutes.isEmpty, let make = computedBindingSubstitutes[syntax.id] else { return nil }
        return make()
    }

    func controlWithComputedBinding(_ call: FunctionCallExprSyntax, at: Int32, resolve: () throws -> Expr) throws -> Expr {
        let bindings = computedBindingArguments(of: call)
        guard let binding = bindings.first else { return try resolve() }
        if bindings.count > 1 {
            throw failure(.unsupportedSyntax, at: position(of: bindings[1]), item: "two Binding(get:set:) arguments in one view", alternative: "bind one of them to @State with $name")
        }
        let isProjection = binding.is(MemberAccessExprSyntax.self)
        let built = try withComputedBinding(binding, at: at) { parts in
            let control = try resolve()
            guard case .view(_, let arguments) = control.kind,
                  let index = arguments.firstIndex(where: { argument in
                      if case .variable(let variable)? = argument?.kind { return variable === parts.box }
                      return false
                  }) else {
                throw failure(
                    .unsupportedSyntax,
                    at: position(of: binding),
                    item: isProjection ? "\(text(of: binding)), a binding through a computed setter or to a property with willSet or didSet, in this view" : "Binding(get:set:) in this view",
                    alternative: isProjection ? projectedSetterAlternative : computedBindingAlternative
                )
            }
            let commit = Expr(.variable(parts.commit), type: parts.commit.type, position: at)
            let argumentIndex = Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
            return Expr(.view(api: computedBindingAPI, arguments: [control, commit, argumentIndex]), type: .view, position: at)
        }
        guard let built else { return try resolve() }
        return built
    }

    func presentationWithComputedBinding(_ call: FunctionCallExprSyntax, at: Int32, resolve: () throws -> Expr) throws -> Expr {
        guard let binding = computedBindingArguments(of: call, labels: ["isPresented", "item"]).first else { return try resolve() }
        let built = try withComputedBinding(binding, at: at) { parts in
            let saved = activeComputedCommit
            let savedRead = activeComputedRead
            activeComputedCommit = parts.commit
            activeComputedRead = parts.read
            defer {
                activeComputedCommit = saved
                activeComputedRead = savedRead
            }
            return try resolve()
        }
        guard let built else { return try resolve() }
        return built
    }

    private func withComputedBinding(_ syntax: ExprSyntax, at: Int32, build: (ComputedBindingParts) throws -> Expr) throws -> Expr? {
        if let member = syntax.as(MemberAccessExprSyntax.self) {
            return try withSetterProjection(member, at: at, build: build)
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else { throw ResolveAbort() }
        let arguments = Array(call.arguments)
        let bindingAt = position(of: call)
        let firstVariable = solver.variableCount
        let valueType = solver.fresh()
        let getter = try coerce(
            try expression(arguments[0].expression, expected: .function(parameters: [], result: valueType)),
            to: .function(parameters: [], result: valueType),
            syntax: arguments[0].expression
        )
        if solver.isLiteralVariable(valueType) {
            solver.applyLiteralDefaults(from: firstVariable)
        }
        let value = solver.shallow(valueType)
        if solver.isPoisoned(value) { throw ResolveAbort() }
        if case .variable = value {
            throw failure(.ambiguous, at: bindingAt, item: "the value type of Binding(get:set:)", alternative: "return a value of a known type from get:")
        }
        let setterType = TypeRef.function(parameters: [value], result: .void)
        let setter = try coerce(try expression(arguments[1].expression, expected: setterType), to: setterType, syntax: arguments[1].expression)
        let getterLocal = Variable(name: "", isMutable: false, type: getter.type, owner: currentFunction)
        let setterLocal = Variable(name: "", isMutable: false, type: setter.type, owner: currentFunction)
        let read = { (variable: Variable) in Expr(.variable(variable), type: variable.type, position: bindingAt) }
        return try finishComputedBinding(
            syntax.id,
            value: value,
            prelude: [.declare(getterLocal, getter), .declare(setterLocal, setter)],
            current: Expr(.closureCall(read(getterLocal), []), type: value, position: bindingAt),
            captured: setterLocal,
            readCaptures: [getterLocal],
            commit: { newValue in .expression(Expr(.closureCall(read(setterLocal), [newValue]), type: .void, position: bindingAt)) },
            bindingAt: bindingAt,
            at: at,
            build: build
        )
    }

    func setterProjectionSyntax(_ syntax: ExprSyntax) -> MemberAccessExprSyntax? {
        guard importsSwiftUI, !setterNames.isEmpty, let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
              setterNames.contains(member.declName.baseName.text), let base = member.base else { return nil }
        var root = base
        while let inner = root.as(MemberAccessExprSyntax.self)?.base {
            root = inner
        }
        guard root.as(DeclReferenceExprSyntax.self)?.baseName.text.hasPrefix("$") == true else { return nil }
        return member
    }

    private func withSetterProjection(_ member: MemberAccessExprSyntax, at: Int32, build: (ComputedBindingParts) throws -> Expr) throws -> Expr? {
        let bindingAt = position(of: member)
        let name = member.declName.baseName.text
        guard let baseSyntax = member.base else { throw ResolveAbort() }
        let base = try expression(baseSyntax)
        if case .stateBox(let owner) = solver.shallow(base.type), membersTable(of: owner)?.setters[name] == nil {
            let baseLocal = Variable(name: "", isMutable: false, type: base.type, owner: currentFunction)
            if let observed = try observedFieldBinding(owner, base: Expr(.variable(baseLocal), type: base.type, position: bindingAt), name: name, at: bindingAt) {
                internalBindingLocals.insert(ObjectIdentifier(baseLocal))
                return try finishComputedBinding(
                    member.id,
                    value: observed.place.type,
                    prelude: [.declare(baseLocal, base)],
                    current: observed.current,
                    captured: baseLocal,
                    readCaptures: [baseLocal],
                    commit: { newValue in .assign(target: observed.place, value: newValue, position: bindingAt) },
                    bindingAt: bindingAt,
                    at: at,
                    build: build
                )
            }
        }
        guard case .stateBox(let owner) = solver.shallow(base.type), let getter = membersTable(of: owner)?.computed[name],
              let setter = membersTable(of: owner)?.setters[name] else {
            return nil
        }
        try requireAccess(isPrivate: getter.isPrivate, in: owner, name, at: bindingAt)
        try requireAccess(isPrivate: setter.isPrivate, in: owner, name, at: bindingAt)
        let baseLocal = Variable(name: "", isMutable: false, type: base.type, owner: currentFunction)
        internalBindingLocals.insert(ObjectIdentifier(baseLocal))
        let ownerValue = { Expr(.bindingValue(Expr(.variable(baseLocal), type: base.type, position: bindingAt)), type: owner, position: bindingAt) }
        return try finishComputedBinding(
            member.id,
            value: getter.result,
            prelude: [.declare(baseLocal, base)],
            current: Expr(.call(getter, [ownerValue()]), type: getter.result, position: bindingAt),
            captured: baseLocal,
            readCaptures: [baseLocal],
            commit: { newValue in .expression(Expr(.mutatingCall(setter, target: ownerValue(), [newValue]), type: .void, position: bindingAt)) },
            bindingAt: bindingAt,
            at: at,
            build: build
        )
    }

    private func finishComputedBinding(
        _ id: SyntaxIdentifier,
        value: TypeRef,
        prelude: [Stmt],
        current currentValue: Expr,
        captured: Variable,
        readCaptures: [Variable],
        commit: (Expr) -> Stmt,
        bindingAt: Int32,
        at: Int32,
        build: (ComputedBindingParts) throws -> Expr
    ) throws -> Expr {
        let local = { (type: TypeRef) in Variable(name: "", isMutable: false, type: type, owner: self.currentFunction) }
        let read = { (variable: Variable) in Expr(.variable(variable), type: variable.type, position: bindingAt) }
        let current = local(value)
        let box = local(.stateBox(value))
        internalBindingLocals.insert(ObjectIdentifier(box))
        let boxValue = { Expr(.stateValue(read(box)), type: value, position: bindingAt) }
        let commitFunction = FunctionDecl(name: "commitBinding", position: bindingAt)
        commitFunction.parent = currentFunction
        commitFunction.result = .void
        box.isCaptured = true
        captured.isCaptured = true
        commitFunction.captures = [box, captured]
        commitFunction.body = [commit(boxValue())]
        allFunctions.append(commitFunction)
        let commitLocal = local(commitFunction.functionType)
        var readDeclaration: Stmt?
        let readLocal = local(.function(parameters: [], result: value))
        let makeRead = { () -> Variable in
            if readDeclaration == nil {
                let readFunction = FunctionDecl(name: "readBinding", position: bindingAt)
                readFunction.parent = self.currentFunction
                readFunction.result = value
                for variable in readCaptures {
                    variable.isCaptured = true
                }
                readFunction.captures = readCaptures
                readFunction.body = [.returnValue(currentValue, position: bindingAt)]
                self.allFunctions.append(readFunction)
                readDeclaration = .declare(readLocal, Expr(.closure(readFunction), type: readFunction.functionType, position: bindingAt))
            }
            return readLocal
        }
        var statements: [Stmt] = prelude + [
            .declare(current, currentValue),
            .declare(box, Expr(.stateSlot(index: 0, defaultValue: read(current)), type: box.type, position: bindingAt)),
            .assign(target: boxValue(), value: read(current), position: bindingAt),
            .declare(commitLocal, Expr(.closure(commitFunction), type: commitFunction.functionType, position: bindingAt)),
        ]
        computedBindingSubstitutes[id] = { read(box) }
        defer { computedBindingSubstitutes[id] = nil }
        let inner = try build(ComputedBindingParts(box: box, commit: commitLocal, read: makeRead))
        if let readDeclaration {
            statements.append(readDeclaration)
        }
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        statements.append(.assign(target: Expr(.variable(result), type: .view, position: at), value: inner, position: at))
        nextViewSite += 1
        return Expr(.viewScope(site: nextViewSite, Expr(.viewStatements(statements, result: result), type: .view, position: at)), type: .view, position: at)
    }
}
