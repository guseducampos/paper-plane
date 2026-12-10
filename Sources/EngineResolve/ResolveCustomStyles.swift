import EngineDiagnostics
import EngineIR
import SwiftSyntax

let customLabelStyleAPI = -52
let labelTitlePartAPI = -53
let labelIconPartAPI = -54
let customButtonStyleAPI = -55
let buttonLabelPartAPI = -56

private let styleAlternative = "declare struct Name: LabelStyle or ButtonStyle with func makeBody(configuration: Configuration) -> some View, and apply it with .labelStyle(Name()) or a static member declared in extension LabelStyle where Self == Name"

enum CustomStyleKind: String {
    case label = "LabelStyle"
    case button = "ButtonStyle"

    var modifierName: String {
        switch self {
        case .label: "labelStyle"
        case .button: "buttonStyle"
        }
    }

    var parts: [String: Int] {
        switch self {
        case .label: ["title": labelTitlePartAPI, "icon": labelIconPartAPI]
        case .button: ["label": buttonLabelPartAPI]
        }
    }
}

extension Resolver {
    func customStyleKind(of type: TypeRef?) -> CustomStyleKind? {
        guard case .structure(let structure)? = type.map(solver.shallow) else { return nil }
        return customStyleStructs[ObjectIdentifier(structure)]
    }

    func styleConfigurationType(_ kind: CustomStyleKind) -> TypeRef {
        if let existing = styleConfigurations[kind] { return .structure(existing) }
        let structure = StructDecl(name: "\(kind.rawValue)Configuration")
        if kind == .button {
            structure.fields = [StructField(name: "isPressed", isMutable: false, type: .bool, hasDefault: false)]
        }
        members[ObjectIdentifier(structure)] = NominalMembers()
        structuresKeptAliveForTheirIdentifiers.append(structure)
        styleConfigurations[kind] = structure
        return .structure(structure)
    }

    func styleConfigurationTypeNamed(_ name: String) -> TypeRef? {
        guard name == "Configuration", let kind = customStyleKind(of: currentTypeContext()) else { return nil }
        return styleConfigurationType(kind)
    }

    func styleConfigurationPart(_ syntax: ExprSyntax) throws -> Expr? {
        guard !styleConfigurations.isEmpty, let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
              let base = member.base?.as(DeclReferenceExprSyntax.self), case .variable(let variable)? = lookup(base.baseName.text),
              case .structure(let structure) = solver.shallow(variable.type),
              let kind = styleConfigurations.first(where: { $0.value === structure })?.key else { return nil }
        let name = member.declName.baseName.text
        guard let api = kind.parts[name] else {
            throw failure(.unsupportedMember, at: position(of: member), item: "configuration.\(name) of a \(kind.rawValue) as a view", alternative: "use \(kind.parts.keys.sorted().map { "configuration.\($0)" }.joined(separator: " or "))")
        }
        return Expr(.view(api: api, arguments: []), type: .view, position: position(of: member))
    }

    func registerStyleShortcuts(_ node: ExtensionDeclSyntax) -> TypeRef? {
        guard importsSwiftUI, let extended = node.extendedType.as(IdentifierTypeSyntax.self),
              let kind = CustomStyleKind(rawValue: extended.name.text), nominalType(named: kind.rawValue) == nil else { return nil }
        let at = position(of: node)
        guard let requirements = node.genericWhereClause?.requirements, requirements.count == 1,
              case .sameTypeRequirement(let same) = requirements.first?.requirement,
              text(of: same.leftType) == "Self", let named = same.rightType.as(TypeSyntax.self).flatMap({ $0.as(IdentifierTypeSyntax.self) }),
              let structure = structNamed(named.name.text), customStyleStructs[ObjectIdentifier(structure)] == kind else {
            report(.unsupportedSyntax, at: at, item: "extension of \(kind.rawValue) other than where Self == a \(kind.rawValue) struct the program declares", alternative: styleAlternative)
            return .void
        }
        for member in node.memberBlock.members {
            guard let variable = member.decl.as(VariableDeclSyntax.self), isStatic(variable.modifiers) else { continue }
            for binding in variable.bindings {
                if let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text {
                    styleShortcuts[kind, default: [:]][name] = structure
                }
            }
        }
        return .structure(structure)
    }

    func checkCustomStyleStructs() {
        for structure in allStructs {
            guard let kind = customStyleStructs[ObjectIdentifier(structure)] else { continue }
            let at = customStylePositions[ObjectIdentifier(structure)] ?? 0
            let bodies = members[ObjectIdentifier(structure)]?.methods["makeBody"] ?? []
            guard bodies.count == 1, let body = bodies.first, body.result == .view, body.parameters.count == 1,
                  body.parameters[0].label == "configuration", body.parameters[0].variable.type == styleConfigurationType(kind) else {
                report(.typeMismatch, at: at, item: "\(structure.name) needs func makeBody(configuration: Configuration) -> some View", alternative: styleAlternative)
                continue
            }
            if structure.fields.contains(where: \.isStateBox) {
                report(.unsupportedSyntax, at: at, item: "@State or another property wrapper in a \(kind.rawValue)", alternative: "keep state in the view that applies the style")
            }
        }
    }

    func customStyleModifier(_ name: String, receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr? {
        guard let kind = [CustomStyleKind.label, .button].first(where: { $0.modifierName == name }),
              customStyleStructs.values.contains(kind), call.arguments.count == 1, let argument = call.arguments.first,
              argument.label == nil, call.trailingClosure == nil else { return nil }
        let syntax = argument.expression
        let style: Expr
        if let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil {
            guard let structure = styleShortcuts[kind]?[member.declName.baseName.text],
                  let getter = members[ObjectIdentifier(structure)]?.staticProperties[member.declName.baseName.text] else { return nil }
            style = Expr(.call(getter, []), type: .structure(structure), position: position(of: syntax))
        } else if let called = syntax.as(FunctionCallExprSyntax.self), let callee = called.calledExpression.as(DeclReferenceExprSyntax.self),
                  let structure = structNamed(callee.baseName.text), customStyleStructs[ObjectIdentifier(structure)] != nil {
            style = try expression(syntax)
        } else {
            return nil
        }
        guard customStyleKind(of: style.type) == kind, case .structure(let structure) = solver.shallow(style.type),
              let makeBody = members[ObjectIdentifier(structure)]?.methods["makeBody"]?.first else {
            throw failure(.typeMismatch, at: position(of: syntax), item: "\(text(of: syntax)) is not a \(kind.rawValue)", alternative: styleAlternative)
        }
        recordReachedView(.structure(structure))
        let locals = LoopLocals(resolver: self, at: at)
        let held = locals.variable("$style", style.type, mutable: false)
        let configuration = styleConfigurationType(kind)
        guard case .structure(let configurationStructure) = configuration else { return nil }
        func body(pressed: Bool) -> Expr {
            let values = kind == .button ? [Expr(.boolLiteral(pressed), type: .bool, position: at)] : []
            let argument = Expr(.structInit(configurationStructure, values), type: configuration, position: at)
            nextViewSite += 1
            return Expr(.viewScope(site: nextViewSite, Expr(.call(makeBody, [locals.read(held), argument]), type: .view, position: at)), type: .view, position: at)
        }
        let bodies = kind == .button ? [body(pressed: false), body(pressed: true)] : [body(pressed: false)]
        let api = kind == .button ? customButtonStyleAPI : customLabelStyleAPI
        let result = locals.variable("", .view)
        let node = Expr(.view(api: api, arguments: [receiver] + bodies), type: .view, position: at)
        return locals.value([.declare(held, style), locals.assign(result, node)], result: result)
    }

    func recordViewCreatedInBuilder(_ structure: StructDecl) {
        recordReachedView(.structure(structure))
    }

    func recordReachedView(_ reached: ReachedView) {
        let owner: ObjectIdentifier
        if let extensionSelf = viewExtensionSelf {
            owner = ObjectIdentifier(extensionSelf.owner)
        } else if case .structure(let structure)? = currentTypeContext() {
            owner = ObjectIdentifier(structure)
        } else {
            return
        }
        viewsCreatedInBuilders[owner, default: []].append(reached)
    }

    func rejectStatefulViewsInButtonStyles() {
        for structure in allStructs where customStyleStructs[ObjectIdentifier(structure)] == .button {
            guard let stateful = statefulViewReached(from: structure) else { continue }
            report(.unsupportedSyntax, at: customStylePositions[ObjectIdentifier(structure)] ?? 0, item: "\(stateful.name), a view with @State, inside the ButtonStyle \(structure.name)", alternative: "keep state in the view that applies the style, and pass values into the style's body")
        }
    }

    private func statefulViewReached(from style: StructDecl) -> StructDecl? {
        var seen: Set<ObjectIdentifier> = [ObjectIdentifier(style)]
        var pending = viewsCreatedInBuilders[ObjectIdentifier(style)] ?? []
        while let next = pending.popLast() {
            guard seen.insert(next.identifier).inserted else { continue }
            if case .structure(let structure) = next, structure.fields.contains(where: \.isStateBox) { return structure }
            pending += viewsCreatedInBuilders[next.identifier] ?? []
        }
        return nil
    }
}

enum ReachedView {
    case structure(StructDecl)
    case viewMethod(FunctionDecl)

    var identifier: ObjectIdentifier {
        switch self {
        case .structure(let structure): ObjectIdentifier(structure)
        case .viewMethod(let function): ObjectIdentifier(function)
        }
    }
}
