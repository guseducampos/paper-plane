import EngineDiagnostics
import EngineIR
import SwiftSyntax

let asyncImageAPI = -58
let loadedImageAPI = -59

private let asyncImageAlternative = "write AsyncImage(url: url), AsyncImage(url: url) { image in image.resizable() } placeholder: { ProgressView() }, or AsyncImage(url: url) { phase in switch phase { case .empty: ...; case .success(let image): ...; case .failure: ... } }"

private enum AsyncImageMode: Int {
    case plain
    case contentAndPlaceholder
    case phases
}

private struct AsyncImageBodies {
    var empty: [Expr] = []
    var success: [Expr] = []
    var failure: [Expr] = []
    var fallback: [Expr] = []
    var covered = 0
}

private let phaseBits = ["empty": 1, "success": 2, "failure": 4]

extension Resolver {
    func loadedImagePart(_ syntax: ExprSyntax) -> Expr? {
        guard !loadedImageVariables.isEmpty, let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil,
              case .variable(let variable)? = lookup(reference.baseName.text),
              loadedImageVariables.contains(ObjectIdentifier(variable)) else { return nil }
        loadedImagePartReads += 1
        return Expr(.view(api: loadedImageAPI, arguments: []), type: .view, position: position(of: syntax))
    }

    func asyncImage(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        if loadedImageScopeDepth > 0 {
            throw failure(.unsupportedSyntax, at: at, item: "AsyncImage inside the content of another AsyncImage", alternative: "put the second AsyncImage beside the first, or in a child view struct")
        }
        let readsOutside = loadedImagePartReads
        defer { loadedImagePartReads = readsOutside }
        var arguments = Array(call.arguments)
        guard let first = arguments.first, first.label?.text == "url" else {
            throw failure(.unsupportedMember, at: at, item: "AsyncImage arguments", alternative: asyncImageAlternative)
        }
        arguments.removeFirst()
        var closures: [(label: String?, closure: ClosureExprSyntax)] = []
        for argument in arguments {
            guard let label = argument.label?.text, label == "content" || label == "placeholder",
                  let closure = argument.expression.as(ClosureExprSyntax.self) else {
                throw failure(.unsupportedMember, at: position(of: argument), item: "AsyncImage argument \(argument.label?.text ?? "_")", alternative: asyncImageAlternative)
            }
            closures.append((label, closure))
        }
        if let trailing = call.trailingClosure { closures.append((nil, trailing)) }
        for extra in call.additionalTrailingClosures { closures.append((extra.label.text, extra.closure)) }
        let address = try asyncImageAddress(first.expression, at: at)
        let mode: AsyncImageMode
        var bodies = AsyncImageBodies()
        switch closures.count {
        case 0:
            mode = .plain
        case 1 where closures[0].label != "placeholder":
            mode = .phases
            bodies = try phaseBodies(closures[0].closure)
        case 2 where closures[0].label != "placeholder" && closures[1].label == "placeholder":
            mode = .contentAndPlaceholder
            bodies.success = try withLoadedImage(closures[0].closure, owner: "AsyncImage content") { try viewBuilderChildren(closures[0].closure.statements) }
            guard closures[1].closure.signature == nil else {
                throw failure(.unsupportedSyntax, at: position(of: closures[1].closure), item: "AsyncImage placeholder with parameters", alternative: asyncImageAlternative)
            }
            bodies.empty = try viewBuilderChildren(closures[1].closure.statements)
        default:
            throw failure(.unsupportedMember, at: at, item: "AsyncImage with these closures", alternative: asyncImageAlternative)
        }
        let modeValue = Expr(.integerLiteral(mode.rawValue, Double(mode.rawValue)), type: .int, position: at)
        let covered = Expr(.integerLiteral(bodies.covered, Double(bodies.covered)), type: .int, position: at)
        let node = Expr(.view(api: asyncImageAPI, arguments: [
            address.value, modeValue, childrenList(bodies.empty, at: at), childrenList(bodies.success, at: at), childrenList(bodies.failure, at: at),
            childrenList(bodies.fallback, at: at), covered,
        ]), type: .view, position: at)
        let result = address.locals.variable("", .view)
        return address.locals.value(address.statements + [address.locals.assign(result, node)], result: result)
    }

    private func asyncImageAddress(_ syntax: ExprSyntax, at: Int32) throws -> (value: Expr, statements: [Stmt], locals: LoopLocals) {
        let urlType = TypeRef.structure(network.url)
        let optionalURL = TypeRef.optional(urlType)
        let url = try coerce(try expression(syntax, expected: optionalURL), to: optionalURL, syntax: syntax)
        let locals = LoopLocals(resolver: self, at: at)
        let held = locals.variable("$url", optionalURL, mutable: false)
        let unwrapped = locals.variable("$unwrapped", urlType, mutable: false)
        let text = locals.variable("$address", .string)
        let statements: [Stmt] = [
            .declare(held, url),
            .declare(text, Expr(.stringLiteral(""), type: .string, position: at)),
            .ifElse(
                [.pattern(.optionalSome(.binding(unwrapped)), locals.read(held))],
                then: [locals.assign(text, Expr(.field(locals.read(unwrapped), 0), type: .string, position: at))],
                otherwise: []
            ),
        ]
        return (locals.read(text), statements, locals)
    }

    private func withLoadedImage<T>(_ closure: ClosureExprSyntax, owner: String, _ body: () throws -> T) throws -> T {
        let name: String
        if closure.signature == nil {
            guard shorthandParameterCount(closure) <= 1 else {
                throw failure(.unsupportedSyntax, at: position(of: closure), item: "\(owner) with more than one parameter", alternative: asyncImageAlternative)
            }
            name = shorthandElement
        } else {
            guard let signature = closure.signature, case .simpleInput(let names)? = signature.parameterClause, names.count == 1,
                  signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil,
                  let parameter = names.first?.name else {
                throw failure(.unsupportedSyntax, at: position(of: closure), item: "\(owner) without one parameter", alternative: asyncImageAlternative)
            }
            name = if case .identifier(let text) = parameter.tokenKind { text } else { "_" }
        }
        loadedImageScopeDepth += 1
        defer { loadedImageScopeDepth -= 1 }
        return try withScope {
            if closure.signature == nil { scope.shorthandClosure = closure.id }
            if name != "_" {
                let variable = Variable(name: name, isMutable: false, type: .structure(loadedImageType), owner: currentFunction)
                loadedImageVariables.insert(ObjectIdentifier(variable))
                scope.variables[name] = variable
            }
            return try body()
        }
    }

    var loadedImageType: StructDecl {
        if let existing = loadedImageStructure { return existing }
        let made = StructDecl(name: "Image")
        members[ObjectIdentifier(made)] = NominalMembers()
        structuresKeptAliveForTheirIdentifiers.append(made)
        loadedImageStructure = made
        return made
    }

    private func phaseBodies(_ closure: ClosureExprSyntax) throws -> AsyncImageBodies {
        let at = position(of: closure)
        guard let signature = closure.signature, case .simpleInput(let names)? = signature.parameterClause, names.count == 1,
              let phaseName = names.first?.name.text, closure.statements.count == 1,
              let switchSyntax = phaseSwitch(closure.statements),
              switchSyntax.subject.as(DeclReferenceExprSyntax.self)?.baseName.text == phaseName else {
            throw failure(.unsupportedSyntax, at: at, item: "AsyncImage phase content other than one switch over the phase", alternative: asyncImageAlternative)
        }
        var bodies = AsyncImageBodies()
        var covered: Set<String> = []
        var fallback: SwitchCaseSyntax?
        for element in switchSyntax.cases {
            guard let switchCase = element.as(SwitchCaseSyntax.self) else {
                throw failure(.unsupportedSyntax, at: position(of: element), item: "#if in an AsyncImage phase switch")
            }
            switch switchCase.label {
            case .default:
                fallback = switchCase
            case .case(let label):
                if switchCase.attribute != nil {
                    throw failure(.unsupportedSyntax, at: position(of: switchCase), item: "@unknown on a phase case", alternative: "write @unknown default: or cover .empty, .success and .failure")
                }
                for item in label.caseItems {
                    if item.whereClause != nil {
                        throw failure(.unsupportedSyntax, at: position(of: item), item: "where clause in an AsyncImage phase switch", alternative: asyncImageAlternative)
                    }
                    let phase = try phaseCase(item.pattern)
                    guard covered.insert(phase.name).inserted else {
                        throw failure(.unsupportedSyntax, at: position(of: item), item: "phase .\(phase.name) handled twice", alternative: asyncImageAlternative)
                    }
                    let views = try phaseViews(switchCase, image: phase.image)
                    bodies.covered |= phaseBits[phase.name] ?? 0
                    switch phase.name {
                    case "empty": bodies.empty = views
                    case "success": bodies.success = views
                    default: bodies.failure = views
                    }
                }
            }
        }
        let missing = ["empty", "success", "failure"].filter { !covered.contains($0) }
        if !missing.isEmpty, fallback == nil {
            throw failure(.nonExhaustiveSwitch, at: position(of: switchSyntax), item: "missing cases: \(missing.joined(separator: ", "))")
        }
        if let fallback {
            bodies.fallback = try phaseViews(fallback, image: nil)
        }
        return bodies
    }

    private func phaseSwitch(_ statements: CodeBlockItemListSyntax) -> SwitchExprSyntax? {
        guard let item = statements.first?.item else { return nil }
        switch item {
        case .expr(let expression): return expression.as(SwitchExprSyntax.self)
        case .stmt(let statement): return statement.as(ExpressionStmtSyntax.self)?.expression.as(SwitchExprSyntax.self)
        default: return nil
        }
    }

    private func phaseCase(_ pattern: PatternSyntax) throws -> (name: String, image: String?) {
        let at = position(of: pattern)
        guard let expression = pattern.as(ExpressionPatternSyntax.self)?.expression else {
            throw failure(.unsupportedSyntax, at: at, item: "phase pattern \(text(of: pattern))", alternative: asyncImageAlternative)
        }
        if let member = expression.as(MemberAccessExprSyntax.self), member.base == nil, ["empty", "failure"].contains(member.declName.baseName.text) {
            return (member.declName.baseName.text, nil)
        }
        guard let call = expression.as(FunctionCallExprSyntax.self), let member = call.calledExpression.as(MemberAccessExprSyntax.self), member.base == nil,
              ["success", "failure"].contains(member.declName.baseName.text), call.arguments.count == 1, call.arguments.first?.label == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "phase pattern \(text(of: pattern))", alternative: asyncImageAlternative)
        }
        let name = member.declName.baseName.text
        guard let inner = call.arguments.first?.expression else { throw ResolveAbort() }
        if inner.is(DiscardAssignmentExprSyntax.self) { return (name, nil) }
        guard name == "success", let bound = inner.as(PatternExprSyntax.self)?.pattern.as(ValueBindingPatternSyntax.self),
              bound.bindingSpecifier.tokenKind == .keyword(.let), let identifier = bound.pattern.as(IdentifierPatternSyntax.self) else {
            throw failure(.unsupportedSyntax, at: at, item: "phase pattern \(text(of: pattern))", alternative: "match .failure without binding the error, and bind the image with .success(let image)")
        }
        return (name, identifier.identifier.text)
    }

    private func phaseViews(_ switchCase: SwitchCaseSyntax, image: String?) throws -> [Expr] {
        let holdsImage = image != nil
        if holdsImage { loadedImageScopeDepth += 1 }
        defer { if holdsImage { loadedImageScopeDepth -= 1 } }
        return try withScope {
            if let image {
                let variable = Variable(name: image, isMutable: false, type: .structure(loadedImageType), owner: currentFunction)
                loadedImageVariables.insert(ObjectIdentifier(variable))
                scope.variables[image] = variable
            }
            return try viewBuilderChildren(switchCase.statements)
        }
    }

    func rejectLoadedImageThroughUserModifier(_ name: String, at: Int32) throws {
        guard viewExtensionMethods[name] != nil || (name == "modifier" && !viewModifierStructs.isEmpty) else { return }
        let item = name == "modifier" ? "a loaded AsyncImage image passed to a ViewModifier" : "a loaded AsyncImage image passed to the View method \(name)"
        throw failure(.unsupportedSyntax, at: at, item: item, alternative: "apply the modifier to the whole AsyncImage, or write its views inline in the AsyncImage's content")
    }

    func rejectModifierOutsideLoadedImageScope(_ name: String, at: Int32) throws {
        guard loadedImageScopeDepth > 0, modifiersDrawnOutsideTheirView.contains(name) else { return }
        throw failure(.unsupportedSyntax, at: at, item: "view modifier \(name) inside an AsyncImage's content, whose views are drawn outside it", alternative: "apply \(name) outside the AsyncImage")
    }
}

private let modifiersDrawnOutsideTheirView = presentationModifierNames.union(["toolbar", "navigationDestination", "searchable", "inspector"])
