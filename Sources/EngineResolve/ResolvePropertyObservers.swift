import EngineDiagnostics
import EngineIR
import SwiftSyntax

let observerAlternative = "observe the value in the view with .onChange(of:), or move the property into an @Observable class or a struct the view holds"
private let observedPlaceAlternative = "declare willSet or didSet on a stored var of a struct or final class that is not a view"

extension Resolver {
    func observerAccessors(_ block: AccessorBlockSyntax?) -> AccessorDeclListSyntax? {
        guard case .accessors(let list)? = block?.accessors,
              list.contains(where: { isObserverSpecifier($0.accessorSpecifier) }) else { return nil }
        return list
    }

    func isObserverSpecifier(_ token: TokenSyntax) -> Bool {
        token.tokenKind == .keyword(.willSet) || token.tokenKind == .keyword(.didSet)
    }

    func declaresStoredObservers(_ binding: PatternBindingSyntax) -> Bool {
        guard let list = observerAccessors(binding.accessorBlock) else { return false }
        return list.allSatisfy { isObserverSpecifier($0.accessorSpecifier) }
    }

    func declareObservers(_ node: VariableDeclSyntax, _ binding: PatternBindingSyntax, accessors list: AccessorDeclListSyntax, owner: TypeRef, inExtension: Bool) {
        guard let (structure, field) = observedField(node, binding, accessors: list, owner: owner, inExtension: inExtension) else { return }
        let observers = PropertyObservers()
        observers.didSetReadsOldValue = false
        observers.firesForOwnWrites = structure.isObservable
        for accessor in list {
            guard let body = accessor.body else { continue }
            let isWillSet = accessor.accessorSpecifier.tokenKind == .keyword(.willSet)
            let function = FunctionDecl(name: accessor.accessorSpecifier.text, position: position(of: accessor))
            let functionScope = Scope(parent: memberScopeParent(of: owner))
            let selfVariable = Variable(name: "self", isMutable: !structure.isClass, type: owner, owner: function)
            function.selfVariable = selfVariable
            function.isMutating = !structure.isClass
            functionScope.variables["self"] = selfVariable
            functionScope.selfVariable = selfVariable
            let name = accessor.parameters?.name.text ?? (isWillSet ? "newValue" : "oldValue")
            let parameter = Variable(name: name, isMutable: false, type: field.type, owner: function)
            function.parameters = [Parameter(label: nil, variable: parameter, defaultValue: nil)]
            functionScope.variables[name] = parameter
            function.result = .void
            function.observedField = field
            allFunctions.append(function)
            if isWillSet {
                observers.willSetFunction = function
            } else {
                observers.didSetFunction = function
                observerOldValues[ObjectIdentifier(parameter)] = observers
                if accessor.parameters != nil {
                    observers.didSetReadsOldValue = true
                }
            }
            deferredBodies.append(DeferredBody { [unowned self] in
                resolveBody(of: function, statementsOf: body.statements, scope: functionScope)
            })
        }
        field.observers = observers
        setterNames.insert(field.name)
    }

    func recordObserverOldValueUse(_ variable: Variable) {
        observerOldValues[ObjectIdentifier(variable)]?.didSetReadsOldValue = true
    }

    func finishPropertyObservers() {
        for observers in observerOldValues.values where !observers.didSetReadsOldValue {
            observers.didSetFunction?.parameters = []
        }
    }

    private func observedField(
        _ node: VariableDeclSyntax,
        _ binding: PatternBindingSyntax,
        accessors list: AccessorDeclListSyntax,
        owner: TypeRef,
        inExtension: Bool
    ) -> (StructDecl, StructField)? {
        let at = position(of: binding)
        if let problem = invalidObserverAccessor(in: list) {
            report(.typeMismatch, at: position(of: problem.accessor), item: problem.item)
            return nil
        }
        guard case .structure(let structure) = owner, !inExtension else {
            let item = inExtension ? "extensions must not contain stored properties" : "enums must not contain stored properties"
            report(.typeMismatch, at: at, item: "\(item), so a property with willSet or didSet cannot be declared here")
            return nil
        }
        if node.bindingSpecifier.tokenKind != .keyword(.var) {
            report(.typeMismatch, at: at, item: "'let' declarations cannot be observing properties", alternative: "declare it with var")
            return nil
        }
        if !node.attributes.isEmpty {
            report(.unsupportedSyntax, at: at, item: "willSet or didSet on the property wrapper \(text(of: node.attributes).trimmingCharacters(in: .whitespacesAndNewlines))", alternative: observerAlternative)
            return nil
        }
        if let kind = viewLikeKind(of: structure) {
            report(.unsupportedSyntax, at: at, item: "willSet or didSet on a property of the \(kind) \(structure.name)", alternative: observerAlternative)
            return nil
        }
        guard let name = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text,
              let field = structure.fields.first(where: { $0.name == name }), field.observers == nil else { return nil }
        if solver.isPoisoned(field.type) { return nil }
        return (structure, field)
    }

    private func invalidObserverAccessor(in list: AccessorDeclListSyntax) -> (accessor: AccessorDeclSyntax, item: String)? {
        var seen: Set<String> = []
        for accessor in list {
            let specifier = accessor.accessorSpecifier.text
            guard isObserverSpecifier(accessor.accessorSpecifier) else {
                return (accessor, "'\(specifier)' cannot be combined with willSet or didSet, which observe a stored property")
            }
            guard seen.insert(specifier).inserted else {
                return (accessor, "a second \(specifier) on one property")
            }
            if accessor.effectSpecifiers != nil {
                return (accessor, "\(specifier) that throws or is async, which Swift does not allow")
            }
            if accessor.modifier != nil || !accessor.attributes.isEmpty {
                return (accessor, "modifier or attribute on \(specifier)")
            }
            if accessor.body == nil {
                return (accessor, "\(specifier) without a body")
            }
        }
        return nil
    }

    private func viewLikeKind(of structure: StructDecl) -> String? {
        let identity = ObjectIdentifier(structure)
        if viewStructs[identity] != nil { return "view" }
        if viewModifierStructs[identity] != nil { return "view modifier" }
        if customStyleStructs[identity] != nil { return "style" }
        if shapeStructs[identity] != nil { return "Shape" }
        return nil
    }

    func observedPropertyRejection(_ binding: PatternBindingSyntax, kind: String) -> (item: String, alternative: String)? {
        guard observerAccessors(binding.accessorBlock) != nil else { return nil }
        return ("willSet or didSet on a \(kind)", "change it through a function that also does the extra work, or \(observedPlaceAlternative)")
    }

    func observedField(onPathTo place: Expr) -> StructField? {
        switch place.kind {
        case .field(let base, let index):
            if case .structure(let structure) = solver.shallow(base.type), index < structure.fields.count, structure.fields[index].observers != nil {
                return structure.fields[index]
            }
            return observedField(onPathTo: base)
        case .subscriptGet(let base, _), .forceUnwrap(let base):
            return observedField(onPathTo: base)
        case .variable(let variable):
            return chainBases[ObjectIdentifier(variable)].flatMap { observedField(onPathTo: $0) }
        default:
            return nil
        }
    }

    func observedFieldBinding(_ owner: TypeRef, base: Expr, name: String, at: Int32) throws -> (current: Expr, place: Expr)? {
        guard case .structure(let value) = solver.shallow(owner),
              let index = value.fields.firstIndex(where: { $0.name == name && $0.observers != nil }) else { return nil }
        let field = value.fields[index]
        try requireAccess(isPrivate: field.isPrivate, in: owner, name, at: at)
        let object = value.isObjectStorage ? classOwners[ObjectIdentifier(value)] : nil
        let container = {
            object.map { self.objectContents(Expr(base.kind, type: .structure($0), position: at)) } ?? Expr(.bindingValue(base), type: owner, position: at)
        }
        let place = { Expr(.field(container(), index), type: field.type, position: at) }
        return (place(), place())
    }

    func rejectObservedFieldBinding(_ field: StructField, at: Int32) throws {
        guard field.observers != nil else { return }
        throw failure(
            .unsupportedSyntax,
            at: at,
            item: "a binding to \(field.name), which has willSet or didSet, here, where its writes would not run them",
            alternative: "pass $value.\(field.name) straight to a control such as TextField, Toggle, Slider or Stepper, whose writes run the observers, or observe the value with .onChange(of:)"
        )
    }

    func observerFunctions(reachedBy expression: Expr) -> [FunctionDecl] {
        guard case .field(let base, let index) = expression.kind, case .structure(let structure) = solver.shallow(base.type),
              index < structure.fields.count else { return [] }
        return structure.fields[index].observers?.functions ?? []
    }
}
