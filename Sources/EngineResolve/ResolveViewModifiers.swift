import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    var isInsideViewModifier: Bool {
        guard case .structure(let structure)? = currentTypeContext() else { return false }
        return viewModifierStructs[ObjectIdentifier(structure)] != nil
    }

    func receivedView(_ syntax: ExprSyntax) -> Expr? {
        guard let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil,
              case .variable(let variable)? = lookup(reference.baseName.text), solver.shallow(variable.type) == .view else { return nil }
        return readReceivedView(variable, at: position(of: syntax))
    }

    func isReceivedView(_ variable: Variable) -> Bool {
        solver.shallow(variable.type) == .view && receivedViewVariables.contains { $0.variable === variable }
    }

    func withinLazyContent<Result>(_ resolve: () throws -> Result) rethrows -> Result {
        lazyContentDepth += 1
        defer { lazyContentDepth -= 1 }
        return try resolve()
    }

    func readReceivedView(_ variable: Variable, at: Int32) -> Expr {
        if lazyContentDepth > 0 {
            let owner = receivedViewVariables.first { $0.variable === variable }?.owner ?? variable.name
            report(.unsupportedSyntax, at: at, item: "\(owner) inside a sheet, popover, alert, dialog, toolbar or navigation destination, which SwiftUI builds afresh each time it appears", alternative: "present a child view struct there instead, as in .sheet(isPresented: $isPresented) { Detail() }")
        }
        let previous = receivedViewReads[ObjectIdentifier(variable)]
        receivedViewReads[ObjectIdentifier(variable)] = ((previous?.positions ?? []).union([at]), min(previous?.position ?? at, at), (previous?.isInBranch ?? false) || viewBranchDepth > 0)
        recordUse(of: variable)
        return Expr(.variable(variable), type: .view, position: at)
    }

    func modifierBody(of structure: StructDecl) -> FunctionDecl? {
        let bodies = members[ObjectIdentifier(structure)]?.methods["body"] ?? []
        guard bodies.count == 1, let body = bodies.first, body.result == .view, body.parameters.count == 1,
              body.parameters[0].label == "content", solver.shallow(body.parameters[0].variable.type) == .view else { return nil }
        return body
    }

    func checkViewModifierStructs() {
        for structure in allStructs {
            guard let at = viewModifierStructs[ObjectIdentifier(structure)] else { continue }
            guard let body = modifierBody(of: structure) else {
                report(.typeMismatch, at: at, item: "\(structure.name) needs func body(content: Content) -> some View", alternative: viewModifierAlternative)
                continue
            }
            receivedViewVariables.append((body.parameters[0].variable, "the content of \(structure.name)"))
        }
    }

    func checkViewExtensionNames() {
        for (name, functions) in viewExtensionMethods {
            for (index, duplicate) in functions.enumerated() where functions.prefix(index).contains(where: { sameSignature($0, duplicate) }) {
                report(.unsupportedSyntax, at: duplicate.position, item: "invalid redeclaration of \(name)() in extension View", alternative: "give each method its own name")
            }
            guard let owner = viewTypeOwningMember(name) else { continue }
            for function in functions {
                report(.unsupportedSyntax, at: function.position, item: "method \(name) in extension View, which \(owner) already has", alternative: "give the method another name, such as \(name)Styled, so every call means the same as in Swift")
            }
        }
    }

    private func sameSignature(_ first: FunctionDecl, _ second: FunctionDecl) -> Bool {
        first.parameters.map { $0.label ?? "_" } == second.parameters.map { $0.label ?? "_" }
            && zip(first.parameters, second.parameters).allSatisfy { solver.shallow($0.variable.type) == solver.shallow($1.variable.type) }
    }

    private func viewTypeOwningMember(_ name: String) -> String? {
        if swiftUIViewMemberNames.contains(name) { return "SwiftUI's View" }
        if let owner = swiftUIViewOwnerByMethod[name] { return owner }
        return allStructs.first { viewStructs[ObjectIdentifier($0)] != nil && hasMember(name, on: .structure($0)) }?.name
    }

    func checkReceivedViewReads() {
        for (variable, owner) in receivedViewVariables {
            guard let reads = receivedViewReads[ObjectIdentifier(variable)] else {
                continue
            }
            if reads.positions.count > 1 || reads.isInBranch {
                report(.unsupportedSyntax, at: reads.position, item: "\(owner) used more than once or inside if, switch or ForEach", alternative: "use it once, outside conditions, and vary its modifiers with values instead, as in content.opacity(isOn ? 1 : 0.5)")
            }
        }
    }

    func viewModifierApplication(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr? {
        guard !viewModifierStructs.isEmpty, call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil,
              call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty else { return nil }
        let wasBuildingView = isBuildingView
        isBuildingView = true
        let instance: Expr
        do {
            defer { isBuildingView = wasBuildingView }
            instance = try expression(argument.expression)
        }
        guard case .structure(let structure) = solver.shallow(instance.type), viewModifierStructs[ObjectIdentifier(structure)] != nil,
              let body = modifierBody(of: structure) else {
            throw failure(.typeMismatch, at: position(of: argument.expression), item: "\(text(of: argument.expression)) is not a ViewModifier", alternative: viewModifierAlternative)
        }
        return applyModifierBody(body, instance: instance, receiver: receiver, at: at)
    }

    func applyModifierBody(_ body: FunctionDecl, instance: Expr?, receiver: Expr, at: Int32) -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let content = locals.variable("$content", .view, mutable: false)
        let result = locals.variable("", .view)
        nextViewSite += 1
        let arguments = (instance.map { [$0] } ?? []) + [locals.read(content)]
        let applied = Expr(.viewScope(site: nextViewSite, Expr(.call(body, arguments), type: .view, position: at)), type: .view, position: at)
        return locals.value([.declare(content, receiver), locals.assign(result, applied)], result: result)
    }

    func implicitSelfModifier(_ name: String, _ call: FunctionCallExprSyntax, at: Int32) throws -> (expression: Expr, concreteType: String?)? {
        guard let selfVariable = viewExtensionSelf, lookup(name) == nil || viewExtensionMethods[name] != nil,
              swiftUIViewMemberNames.contains(name) || viewExtensionMethods[name] != nil else { return nil }
        return try appliedModifier(name, base: (readReceivedView(selfVariable, at: at), nil), call: call, at: at)
    }

    func viewExtensionCall(_ name: String, receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr? {
        guard let declared = viewExtensionMethods[name], !declared.isEmpty else { return nil }
        let candidates = declared.filter(isVisibleMember)
        guard !candidates.isEmpty else {
            try requireModuleAccess(declaredIn: functionFile[ObjectIdentifier(declared[0])], isPublic: false, name, at: at)
            return nil
        }
        let callArguments = try arguments(of: call)
        let function = try selectOverload(candidates, callArguments, name: name, at: at)
        recordReachedView(.viewMethod(function))
        let values = try applied(function, callArguments, at: at)
        let locals = LoopLocals(resolver: self, at: at)
        let received = locals.variable("$received", .view, mutable: false)
        let result = locals.variable("", .view)
        nextViewSite += 1
        let view = Expr(.viewScope(site: nextViewSite, Expr(.call(function, [locals.read(received)] + values), type: .view, position: at)), type: .view, position: at)
        return locals.value([.declare(received, receiver), locals.assign(result, view)], result: result)
    }
}

let viewModifierAlternative = "declare struct Name: ViewModifier with func body(content: Content) -> some View, and apply it with .modifier(Name()) or a method in extension View that returns modifier(Name())"

private let swiftUIViewOwnerByMethod: [String: String] = {
    var owners: [String: String] = [:]
    for entry in swiftUIEntries where swiftUIViewNames.contains(entry.owner) {
        if let existing = owners[entry.name], existing <= entry.owner { continue }
        owners[entry.name] = entry.owner
    }
    for owner in swiftUIConcreteMethods.keys.sorted() {
        for method in swiftUIConcreteMethods[owner] ?? [] where owners[method] == nil {
            owners[method] = owner
        }
    }
    return owners
}()
