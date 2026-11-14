import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func isStatic(_ modifiers: DeclModifierListSyntax) -> Bool {
        modifiers.contains { $0.name.text == "static" }
    }

    func declareStaticProperties(_ node: VariableDeclSyntax, owner: TypeRef) {
        if !node.attributes.isEmpty {
            report(.unsupportedSyntax, at: position(of: node), item: "attribute \(text(of: node.attributes))")
        }
        let isConstant = node.bindingSpecifier.tokenKind == .keyword(.let)
        for binding in node.bindings {
            let at = position(of: binding)
            guard let identifier = binding.pattern.as(IdentifierPatternSyntax.self) else {
                report(.unsupportedSyntax, at: at, item: "pattern in a static property")
                continue
            }
            let name = identifier.identifier.text
            guard let table = membersTable(of: owner), table.staticProperties[name] == nil, !isEnumCase(name, of: owner),
                  table.staticMethods[name]?.contains(where: \.parameters.isEmpty) != true else {
                report(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
                continue
            }
            let getter = FunctionDecl(name: name, position: at)
            staticFunctionOwners[ObjectIdentifier(getter)] = owner
            getter.isPrivate = node.modifiers.contains { $0.name.text == "private" }
            getter.isBelowInternalAccess = getter.isPrivate || node.modifiers.contains { $0.name.text == "fileprivate" }
            let functionScope = Scope(parent: mainScope)
            functionScope.staticOwner = owner
            let annotated: TypeRef?
            do {
                annotated = try binding.typeAnnotation.map { try resolveType($0.type) }
            } catch {
                annotated = solver.freshPoison()
            }
            allFunctions.append(getter)
            table.staticProperties[name] = getter
            if let accessors = binding.accessorBlock {
                if binding.initializer != nil {
                    report(.typeMismatch, at: at, item: "computed static property '\(name)' with an initial value")
                }
                declareStaticComputedProperty(getter, accessors: accessors, annotated: annotated, isConstant: isConstant, scope: functionScope, at: at)
                continue
            }
            guard isConstant else {
                getter.result = annotated ?? solver.freshPoison()
                report(
                    .typeMismatch,
                    at: at,
                    item: "static property '\(name)' is not concurrency-safe because it is nonisolated global shared mutable state",
                    alternative: "declare it with let"
                )
                continue
            }
            guard let initializer = binding.initializer?.value else {
                getter.result = annotated ?? solver.freshPoison()
                report(.typeMismatch, at: at, item: "static property '\(name)' needs an initial value")
                continue
            }
            getter.result = annotated ?? solver.fresh()
            let storage = Variable(name: "\(typeName(of: owner)).\(name)", isMutable: true, type: getter.result, owner: main)
            storage.isFileScope = true
            storage.isGlobal = true
            let flag = Variable(name: "\(typeName(of: owner)).\(name).initialized", isMutable: true, type: .bool, owner: main)
            flag.isFileScope = true
            flag.isGlobal = true
            staticFlagDeclarations.append(.declare(flag, Expr(.boolLiteral(false), type: .bool, position: at)))
            pendingStaticInitializers.append(PendingStaticInitializer(getter: getter, storage: storage, flag: flag, value: initializer, scope: functionScope, isAnnotated: annotated != nil))
        }
    }

    private func declareStaticComputedProperty(
        _ getter: FunctionDecl,
        accessors: AccessorBlockSyntax,
        annotated: TypeRef?,
        isConstant: Bool,
        scope functionScope: Scope,
        at: Int32
    ) {
        guard let annotated, !isConstant else {
            getter.result = annotated ?? solver.freshPoison()
            report(.unsupportedSyntax, at: at, item: "computed static property without var and a type annotation")
            return
        }
        getter.result = annotated
        let statements: CodeBlockItemListSyntax
        switch accessors.accessors {
        case .getter(let items):
            statements = items
        case .accessors(let list):
            guard list.count == 1, let only = list.first, only.accessorSpecifier.tokenKind == .keyword(.get), let body = only.body,
                  only.effectSpecifiers == nil, only.modifier == nil, only.attributes.isEmpty else {
                report(.unsupportedSyntax, at: at, item: "static property setter, observer or effects")
                return
            }
            statements = body.statements
        }
        deferredBodies.append(DeferredBody { [unowned self] in
            resolveBody(of: getter, statementsOf: statements, scope: functionScope)
        })
    }

    func resolveStaticInitializers() {
        for pending in pendingStaticInitializers {
            withFunctionContext(pending.getter, scope: pending.scope) {
                let start = solver.variableCount
                defer { finishStatement(typeVariablesFrom: start) }
                let at = position(of: pending.value)
                guard let value = try? initialValue(pending.value, of: pending.getter.name, declared: pending.getter.result, isAnnotated: pending.isAnnotated) else {
                    return
                }
                deferredChecks.append(.inferred(pending.getter.result, item: "'\(pending.getter.name)'", position: at))
                if isNotSendable(pending.getter.result) {
                    report(.typeMismatch, at: at, item: "static property '\(pending.getter.name)' is not concurrency-safe because its type is not Sendable")
                }
                let flag = Expr(.variable(pending.flag), type: .bool, position: at)
                let stored = Expr(.variable(pending.storage), type: pending.storage.type, position: at)
                pending.getter.body = [
                    .ifElse(
                        [.boolean(Expr(.logicalNot(flag), type: .bool, position: at))],
                        then: [.declare(pending.storage, value), .assign(target: flag, value: Expr(.boolLiteral(true), type: .bool, position: at), position: at)],
                        otherwise: []
                    ),
                    .returnValue(stored, position: at),
                ]
            }
        }
        pendingStaticInitializers = []
    }

    private func isNotSendable(_ type: TypeRef) -> Bool {
        var visited: Set<ObjectIdentifier> = []
        return isNotSendable(type, visited: &visited)
    }

    private func isNotSendable(_ type: TypeRef, visited: inout Set<ObjectIdentifier>) -> Bool {
        switch solver.shallow(type) {
        case .function, .stateBox, .view, .swiftUIValue("LocalizedStringKey"): return true
        case .array(let element), .optional(let element): return isNotSendable(element, visited: &visited)
        case .structure(let structure):
            guard visited.insert(ObjectIdentifier(structure)).inserted else { return false }
            return structure.fields.contains { isNotSendable($0.type, visited: &visited) }
        case .enumeration(let enumeration):
            guard visited.insert(ObjectIdentifier(enumeration)).inserted else { return false }
            return enumeration.cases.contains { $0.payload.contains { isNotSendable($0.type, visited: &visited) } }
        default: return false
        }
    }

    func typeName(of type: TypeRef) -> String {
        switch type {
        case .structure(let structure): structure.name
        case .enumeration(let enumeration): enumeration.name
        default: solver.describe(type)
        }
    }

    func isEnumCase(_ name: String, of owner: TypeRef) -> Bool {
        guard case .enumeration(let enumeration) = solver.shallow(owner) else { return false }
        return enumeration.cases.contains { $0.name == name }
    }

    func staticType(named name: String) -> TypeRef? {
        if name == "Self", lookup("Self") == nil { return enclosingNominalType() }
        guard lookup(name) == nil else { return nil }
        if let structure = structs[name] { return .structure(structure) }
        if let enumeration = enums[name] { return .enumeration(enumeration) }
        return nil
    }

    func staticPropertyRead(_ name: String, of owner: TypeRef, at: Int32) throws -> Expr? {
        guard let getter = membersTable(of: owner)?.staticProperties[name] else { return nil }
        try requireAccess(isPrivate: getter.isPrivate, in: owner, name, at: at)
        return Expr(.call(getter, []), type: getter.result, position: at)
    }

    func staticMethodCall(_ name: String, of owner: TypeRef, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        if let methods = membersTable(of: owner)?.staticMethods[name] {
            let function = try selectOverload(visibleOverloads(methods, in: owner), callArguments, name: name, at: at)
            try requireAccess(isPrivate: function.isPrivate, in: owner, name, at: at)
            return Expr(.call(function, try applied(function, callArguments, at: at)), type: function.result, position: at)
        }
        if membersTable(of: owner)?.staticProperties[name] != nil {
            throw failure(.unsupportedSyntax, at: at, item: "calling the static property \(name)")
        }
        return nil
    }

    func staticImplicitMember(_ name: String, arguments: CallArguments?, type: TypeRef, at: Int32) throws -> Expr? {
        guard hasStaticMember(name, on: type) else { return nil }
        let value: Expr?
        if let arguments {
            value = try staticMethodCall(name, of: type, arguments, at: at)
        } else {
            value = try staticPropertyRead(name, of: type, at: at)
        }
        guard let value else { return nil }
        return try coerceResolved(value, to: type, at: at)
    }

    func collectStaticNames(_ declarations: [DeclSyntax]) {
        for declaration in declarations {
            let typeName: String
            let block: MemberBlockSyntax
            if let node = declaration.as(StructDeclSyntax.self) {
                (typeName, block) = (node.name.text, node.memberBlock)
            } else if let node = declaration.as(EnumDeclSyntax.self) {
                (typeName, block) = (node.name.text, node.memberBlock)
            } else if let node = declaration.as(ExtensionDeclSyntax.self), let extended = node.extendedType.as(IdentifierTypeSyntax.self) {
                (typeName, block) = (extended.name.text, node.memberBlock)
            } else {
                continue
            }
            for member in block.members {
                if let function = member.decl.as(FunctionDeclSyntax.self), isStatic(function.modifiers) {
                    staticNamesInSource[typeName, default: []].insert(function.name.text)
                } else if let variable = member.decl.as(VariableDeclSyntax.self), isStatic(variable.modifiers) {
                    for binding in variable.bindings {
                        if let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text {
                            staticNamesInSource[typeName, default: []].insert(name)
                        }
                    }
                }
            }
        }
    }

    func undeclaredStatic(_ name: String, owner: TypeRef, at: Int32) -> ResolveAbort {
        failure(
            .unsupportedSyntax,
            at: at,
            item: "static member '\(name)' of \(typeName(of: owner)) used in a default value above its declaration",
            alternative: "declare \(name) before the member that uses it"
        )
    }

    func misplacedMember(_ name: String, owner: TypeRef, isStatic: Bool, at: Int32) -> ResolveAbort {
        if isStatic {
            return failure(.unknownName, at: at, item: "static member '\(name)' used on an instance", alternative: "write \(typeName(of: owner)).\(name) or Self.\(name)")
        }
        return failure(.unknownName, at: at, item: "instance member '\(name)' used without an instance of \(typeName(of: owner))")
    }

}
