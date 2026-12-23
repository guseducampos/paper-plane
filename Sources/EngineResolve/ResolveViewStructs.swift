import Foundation
import EngineDiagnostics
import EngineIR
import EngineParse
import SwiftSyntax

let unscrollableRowIdentity = 0
let engineRowIdentity = 7
private let characterIdentityKind = 8
private let substringIdentityKind = 9
private let firstEnumIdentityKind = 10

private let rootViewName = "ContentView"
let focusStateWrapper = "FocusState"

let pendingPropertyWrapperAlternatives: [String: String] = [
    "@GestureState": "the engine supports onTapGesture and onLongPressGesture with @State, and a Slider for dragging a value",
    "@Namespace": "matchedGeometryEffect is not supported; animate frame, offset or opacity with withAnimation, or use a transition",
    "@StateObject": "mark the class @Observable and own it with @State private var model = Model()",
    "@ObservedObject": "mark the class @Observable and pass it as let model: Model, or @Bindable var model: Model to bind its properties",
    "@EnvironmentObject": "mark the class @Observable, put it in the environment with .environment(model), and read it with @Environment(Model.self)",
    "@Published": "mark the class @Observable and declare a plain var",
    "@SceneStorage": "programs cannot read or write the host's stored scene state; keep the value in @State private var, with the same default",
]

func propertyWrapperName(_ attribute: String) -> String {
    String(attribute.prefix { $0 != "(" }).trimmingCharacters(in: .whitespacesAndNewlines)
}

extension Resolver {
    func findSwiftUIImports(in parsedFiles: [ParsedFile]) {
        for (index, file) in parsedFiles.enumerated() {
            let imported = Set(file.tree.statements.compactMap { item -> String? in
                guard case .decl(let declaration) = item.item, let node = declaration.as(ImportDeclSyntax.self) else {
                    return nil
                }
                return withFileContext(index) { text(of: node.path) }
            })
            fileImports[index] = imported
            if imported.contains("SwiftUI") { anyFileImportsSwiftUI = true }
            if imported.contains(chartsModule) { anyFileImportsCharts = true }
            if imported.contains(capabilityModuleName) { anyFileImportsCapabilities = true }
        }
        let first = fileImports.first ?? []
        importsSwiftUI = first.contains("SwiftUI")
        importsCharts = first.contains(chartsModule)
        importsCapabilities = first.contains(capabilityModuleName)
    }

    func importedAPIs(_ key: String) -> [ViewAPI] {
        (importsCharts ? swiftUIAPIsByName[key] : swiftUIOnlyAPIsByName[key]) ?? []
    }

    func checkIdentifiableConformances() {
        for structure in allStructs {
            guard let at = identifiableStructs[ObjectIdentifier(structure)], !archetypes.contains(ObjectIdentifier(structure)) else { continue }
            let required = identifiableAccess[ObjectIdentifier(structure)] ?? .internal
            guard let field = structure.fields.first(where: { $0.name == "id" && !$0.isStateBox }) else {
                guard let getter = members[ObjectIdentifier(structure)]?.computed["id"] else {
                    report(.typeMismatch, at: at, item: "type '\(structure.name)' does not conform to protocol 'Identifiable'", alternative: "add let id = UUID()")
                    continue
                }
                if getterAccessRank(getter) < required {
                    report(.typeMismatch, at: at, item: "property 'id' must be declared \(required) to satisfy 'Identifiable'")
                }
                reportUnsupportedIdentity(getter.result, of: structure.name, at: at)
                continue
            }
            if field.accessRank < required {
                report(.typeMismatch, at: at, item: "property 'id' must be declared \(required) to satisfy 'Identifiable'")
            }
            reportUnsupportedIdentity(field.type, of: structure.name, at: at)
        }
    }

    func reportUnsupportedIdentity(_ type: TypeRef, of owner: String, at: Int32) {
        guard !solver.isPoisoned(type), identityKind(of: type) == nil else { return }
        report(
            .unsupportedType,
            at: at,
            item: "Identifiable id of type \(solver.describe(type)) in \(owner)",
            alternative: "use an id of type \(supportedIdentityTypes)"
        )
    }

    func identifiableID(of base: Expr, at: Int32) throws -> Expr? {
        guard let id = try identifiableValue(of: base, at: at) else { return nil }
        return try rowKey(id, owner: "Identifiable", at: at)
    }

    func identifiableValue(of base: Expr, at: Int32) throws -> Expr? {
        let id: Expr
        if case .enumeration(let enumeration) = solver.shallow(base.type), identifiableEnums[ObjectIdentifier(enumeration)] != nil {
            guard let getter = members[ObjectIdentifier(enumeration)]?.computed["id"] else { throw ResolveAbort() }
            id = Expr(.call(getter, [base]), type: getter.result, position: at)
        } else if case .structure(let structure) = solver.shallow(base.type), identifiableStructs[ObjectIdentifier(structure)] != nil {
            if let index = structure.fields.firstIndex(where: { $0.name == "id" && !$0.isStateBox }) {
                id = Expr(.field(base, index), type: structure.fields[index].type, position: at)
            } else if let getter = members[ObjectIdentifier(structure)]?.computed["id"] {
                id = Expr(.call(getter, [base]), type: getter.result, position: at)
            } else {
                throw ResolveAbort()
            }
        } else {
            return nil
        }
        guard identityKind(of: id.type) != nil || isHashableArchetype(id.type) else { throw ResolveAbort() }
        return id
    }

    func identityKind(of type: TypeRef) -> IdentityKind? {
        switch solver.shallow(type) {
        case .int: .number
        case .string, .character, .substring: .text
        case .uuid: .uuid
        case .date: .date
        case .enumeration(let enumeration) where !enumeration.hasPayloads && caseIndexFunctions[ObjectIdentifier(enumeration)] != nil: .caseIndex(enumeration)
        default: nil
        }
    }

    func rowKey(_ id: Expr, owner: String, at: Int32) throws -> Expr {
        let key = try untrackedRowKey(id, owner: owner, at: at)
        lastRowIdentityKind = identityKindCode(of: id.type)
        return key
    }

    func identityKindCode(of type: TypeRef) -> Int {
        switch solver.shallow(type) {
        case .int: return 1
        case .string: return 2
        case .character: return characterIdentityKind
        case .substring: return substringIdentityKind
        case .uuid: return 3
        case .date: return 4
        case .array(let element): return solver.shallow(element) == .string ? 6 : 5
        case .enumeration(let enumeration):
            let identity = ObjectIdentifier(enumeration)
            if let known = enumIdentityKinds[identity] { return known }
            let code = firstEnumIdentityKind + enumIdentityKinds.count
            enumIdentityKinds[identity] = code
            return code
        default: return engineRowIdentity
        }
    }

    private func untrackedRowKey(_ id: Expr, owner: String, at: Int32) throws -> Expr {
        switch identityKind(of: id.type) {
        case .number?:
            return id
        case .text?:
            return solver.shallow(id.type) == .string ? id : Expr(id.kind, type: .string, position: id.position)
        case .uuid?:
            return Expr(.builtin(.uuidString, [id]), type: .string, position: id.position)
        case .date?:
            return library(.dateRowKey, [id], .int, at: id.position)
        case .caseIndex(let enumeration)?:
            guard let index = caseIndex(of: id, in: enumeration) else { throw ResolveAbort() }
            return index
        case nil:
            if solver.isPoisoned(id.type) { throw ResolveAbort() }
            if isHashableArchetype(id.type) { return integerConstant(0, at: id.position) }
            if case .array(let element) = solver.shallow(id.type), [.int, .string].contains(solver.shallow(element)) {
                return Expr(.interpolation([id]), type: .string, position: id.position)
            }
            throw failure(.unsupportedType, at: at, item: "\(owner) id of type \(solver.describe(id.type))", alternative: "use an id of type \(supportedIdentityTypes)")
        }
    }

    private func isHashableArchetype(_ type: TypeRef) -> Bool {
        guard case .structure(let structure) = solver.shallow(type), archetypes.contains(ObjectIdentifier(structure)) else { return false }
        return archetypeConstraints[ObjectIdentifier(structure)] == "Hashable"
    }

    var supportedIdentityTypes: String {
        "Int, String, Character, Substring, UUID, Date or an enum without payloads"
    }

    func isStateDeclaration(_ node: VariableDeclSyntax) -> Bool {
        guard importsSwiftUI, node.attributes.count == 1 else { return false }
        let wrapper = String(text(of: node.attributes).dropFirst())
        return (wrapper == "State" || wrapper == "Binding" || wrapper == focusStateWrapper) && nominalType(named: wrapper) == nil
    }

    func stateSlot(_ field: StructField, in structure: StructDecl, defaultValue: Expr) -> Expr {
        let boxes = structure.fields.filter(\.isStateBox)
        let index = boxes.firstIndex { $0 === field } ?? boxes.count
        let declared = field.isFocusState ? nil : DeclaredState(view: structure, field: field)
        return Expr(.stateSlot(index: index, defaultValue: defaultValue, declared: declared), type: field.type, position: defaultValue.position)
    }

    func resolveStateProperty(_ node: VariableDeclSyntax, in structure: StructDecl) {
        let at = position(of: node)
        let isBinding = text(of: node.attributes) == "@Binding"
        let wrapper = text(of: node.attributes)
        guard viewStructs[ObjectIdentifier(structure)] != nil || viewModifierStructs[ObjectIdentifier(structure)] != nil else {
            report(.unsupportedSyntax, at: at, item: "\(wrapper) outside a view")
            return
        }
        guard node.bindingSpecifier.tokenKind == .keyword(.var), node.bindings.count == 1, let binding = node.bindings.first,
              binding.accessorBlock == nil, let identifier = binding.pattern.as(IdentifierPatternSyntax.self) else {
            report(.unsupportedSyntax, at: at, item: "\(wrapper) needs a single var")
            return
        }
        let isFocusState = wrapper == "@\(focusStateWrapper)"
        if isFocusState, binding.initializer != nil || binding.typeAnnotation == nil {
            let item = binding.initializer != nil ? "default value of @FocusState, which has no initializer that takes one" : "@FocusState without a type"
            report(.typeMismatch, at: at, item: item, alternative: "write @FocusState private var name: Bool, or name: Field? for an enum Field")
            return
        }
        let isOptional = binding.typeAnnotation?.type.is(OptionalTypeSyntax.self) == true
        let lacksRequiredParts = isBinding ? binding.initializer != nil || binding.typeAnnotation == nil : binding.initializer == nil && !isOptional
        if !isFocusState, lacksRequiredParts {
            report(.unsupportedSyntax, at: at, item: isBinding ? "@Binding needs a type and no default" : "@State needs a default value")
            return
        }
        var type: TypeRef = solver.fresh()
        if let annotation = binding.typeAnnotation?.type {
            type = (try? resolveType(annotation)) ?? solver.freshPoison()
        }
        let name = identifier.identifier.text
        let isRepeated = structure.fields.contains { field in
            field.name == name || field.name == "_\(name)" || (field.isStateBox && "_\(field.name)" == name)
        }
        if isRepeated {
            report(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
            return
        }
        let field = StructField(name: name, isMutable: false, type: .stateBox(type), hasDefault: !isBinding)
        field.isStateBox = true
        field.isBinding = isBinding
        field.isFocusState = isFocusState
        field.isPrivate = node.modifiers.contains { $0.name.text == "private" }
        field.accessRank = accessRank(node.modifiers)
        fieldFile[ObjectIdentifier(field)] = currentFileIndex
        structure.fields.append(field)
        fieldPositions[ObjectIdentifier(field)] = at
        if isBinding { return }
        if isFocusState {
            focusStateFields.append((field, at))
            let initial = isOptional ? Expr(.nilLiteral, type: type, position: at) : Expr(.boolLiteral(false), type: .bool, position: at)
            field.defaultValue = stateSlot(field, in: structure, defaultValue: initial)
            return
        }
        if let initializer = binding.initializer?.value {
            pendingFieldDefaults.append(PendingFieldDefault(owner: structure, field: field, value: initializer, isAnnotated: binding.typeAnnotation != nil))
        } else {
            field.defaultValue = stateSlot(field, in: structure, defaultValue: Expr(.nilLiteral, type: type, position: at))
        }
    }

    func projectedState(_ name: String, at: Int32, allowingFocusState: Bool = false) throws -> Expr {
        if let bindable = try bindableProjection(name, at: at) {
            return bindable
        }
        guard let selfVariable = enclosingSelf(withMember: name), case .structure(let structure) = solver.shallow(selfVariable.type),
              let index = structure.fields.firstIndex(where: { $0.name == name && $0.isStateBox }) else {
            let alternative = lookup(name) == nil ? nil : "only @State and @Binding properties have a $ projection; declare \(name) with @State, or pass the binding the view received"
            throw failure(.unknownName, at: at, item: "$\(name)", alternative: alternative)
        }
        if structure.fields[index].isFocusState, !allowingFocusState {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "$\(name), a FocusState binding, outside .focused",
                alternative: "pass $\(name) to .focused(_:) or .focused(_:equals:), and read or set \(name) itself elsewhere"
            )
        }
        recordUse(of: selfVariable)
        let base = Expr(.variable(selfVariable), type: selfVariable.type, position: at)
        try rejectStateAccessInInitializer(structure.fields[index], of: base, at: at)
        return Expr(.field(base, index), type: structure.fields[index].type, position: at)
    }

    func makeActionInvoker() -> FunctionDecl {
        let function = FunctionDecl(name: "invokeAction", position: 0)
        let type = TypeRef.function(parameters: [], result: .void)
        let closure = Variable(name: "action", isMutable: false, type: type, owner: function)
        function.parameters = [Parameter(label: nil, variable: closure, defaultValue: nil)]
        let callee = Expr(.variable(closure), type: type, position: 0)
        function.body = [.expression(Expr(.closureCall(callee, []), type: .void, position: 0))]
        allFunctions.append(function)
        return function
    }

    func rejectGlobalShadowedByViewMember(_ name: String, at: Int32) throws {
        if let fieldDefaultOwner, isMember(name, of: fieldDefaultOwner) {
            throw failure(.ambiguous, at: at, item: "\(name) is a member of \(fieldDefaultOwner.name), so a default cannot call it")
        }
        var function: FunctionDecl? = currentFunction
        while let current = function {
            if case .structure(let structure)? = current.selfVariable?.type, isViewMember(name, of: structure) {
                throw failure(.ambiguous, at: at, item: "\(name) means the View member here, not the global", alternative: "rename the global")
            }
            function = current.parent
        }
    }

    private func isMember(_ name: String, of structure: StructDecl) -> Bool {
        hasMember(name, on: .structure(structure)) || structure.fields.contains { $0.name == name }
            || isViewMember(name, of: structure)
    }

    private func isViewMember(_ name: String, of structure: StructDecl) -> Bool {
        guard viewStructs[ObjectIdentifier(structure)] != nil else { return false }
        let isStateStorage = name.hasPrefix("_")
            && structure.fields.contains { $0.isStateBox && $0.name == String(name.dropFirst()) }
        let isChartsMember = importsCharts && chartsViewMemberNames.contains(name)
        return swiftUIViewMemberNames.contains(name) || isChartsMember || isStateStorage || name == "Body"
    }

    func rejectRecursiveViewHelpers() {
        let helpers = Set(viewHelpers.map(ObjectIdentifier.init))
        var calls: [ObjectIdentifier: [FunctionDecl]] = [:]
        for helper in viewHelpers {
            var found: [FunctionDecl] = []
            for statement in helper.body {
                for expression in statement.expressions {
                    collectHelperCalls(expression, helpers: helpers, into: &found)
                }
            }
            calls[ObjectIdentifier(helper)] = found
        }
        for component in stronglyConnectedHelpers(calls) {
            let isCycle = component.count > 1 || component.contains { helper in
                calls[ObjectIdentifier(helper)]?.contains { $0 === helper } == true
            }
            guard isCycle else { continue }
            for helper in component {
                report(.unsupportedSyntax, at: helper.position, item: "view helper \(helper.name) that reaches itself", alternative: "use a child view struct for recursion")
            }
        }
        rejectButtonsInsideButtonLabels(calls)
    }

    private func rejectButtonsInsideButtonLabels(_ calls: [ObjectIdentifier: [FunctionDecl]]) {
        guard !helpersInsideButtons.isEmpty else { return }
        let buttons = swiftUIButtonOnlyAPIs
        for (helper, at) in helpersInsideButtons {
            var seen = Set<ObjectIdentifier>()
            var pending = [helper]
            while let next = pending.popLast() {
                guard seen.insert(ObjectIdentifier(next)).inserted else { continue }
                if next.body.contains(where: { $0.expressions.contains { buildsView(in: $0, apis: buttons) } }) {
                    report(.unsupportedSyntax, at: at, item: "Button inside a Button, through view helper \(helper.name)", alternative: "put the buttons side by side")
                    break
                }
                pending.append(contentsOf: calls[ObjectIdentifier(next)] ?? [])
            }
        }
    }

    private func buildsView(in expression: Expr, apis: Set<Int>) -> Bool {
        if case .view(let api, _) = expression.kind, apis.contains(api) { return true }
        return expression.children.contains { buildsView(in: $0, apis: apis) }
    }

    private func stronglyConnectedHelpers(_ calls: [ObjectIdentifier: [FunctionDecl]]) -> [[FunctionDecl]] {
        var index: [ObjectIdentifier: Int] = [:]
        var low: [ObjectIdentifier: Int] = [:]
        var onStack = Set<ObjectIdentifier>()
        var stack: [FunctionDecl] = []
        var components: [[FunctionDecl]] = []
        var counter = 0
        for root in viewHelpers where index[ObjectIdentifier(root)] == nil {
            var work: [(FunctionDecl, Int)] = [(root, 0)]
            while let (current, next) = work.last {
                let key = ObjectIdentifier(current)
                if next == 0 {
                    index[key] = counter
                    low[key] = counter
                    counter += 1
                    stack.append(current)
                    onStack.insert(key)
                }
                let callees = calls[key] ?? []
                if next < callees.count {
                    work[work.count - 1].1 += 1
                    let callee = callees[next]
                    let calleeKey = ObjectIdentifier(callee)
                    if index[calleeKey] == nil {
                        work.append((callee, 0))
                    } else if onStack.contains(calleeKey) {
                        low[key] = min(low[key] ?? 0, index[calleeKey] ?? 0)
                    }
                    continue
                }
                work.removeLast()
                if let parent = work.last {
                    let parentKey = ObjectIdentifier(parent.0)
                    low[parentKey] = min(low[parentKey] ?? 0, low[key] ?? 0)
                }
                if low[key] == index[key] {
                    var component: [FunctionDecl] = []
                    while let member = stack.popLast() {
                        onStack.remove(ObjectIdentifier(member))
                        component.append(member)
                        if member === current { break }
                    }
                    components.append(component)
                }
            }
        }
        return components
    }

    private func collectHelperCalls(_ expression: Expr, helpers: Set<ObjectIdentifier>, into found: inout [FunctionDecl]) {
        if case .call(let function, _) = expression.kind, helpers.contains(ObjectIdentifier(function)) {
            found.append(function)
        }
        for child in expression.children {
            collectHelperCalls(child, helpers: helpers, into: &found)
        }
    }

    func checkViewConformances() {
        for (identifier, at) in viewStructs {
            guard let table = members[identifier] else { continue }
            guard let body = table.computed["body"] else {
                report(.typeMismatch, at: at, item: "a View needs var body: some View")
                continue
            }
            if body.result == .swiftUIValue(textValueType) {
                report(.unsupportedSyntax, at: body.position, item: "var body: Text", alternative: "write var body: some View")
                continue
            }
            if (body.result != .view && !solver.isPoisoned(body.result)) || body.isBelowInternalAccess {
                report(.typeMismatch, at: at, item: "a View needs var body: some View")
            }
        }
    }

    func makeRootView() -> FunctionDecl? {
        guard let structure = structs[rootViewName], let at = viewStructs[ObjectIdentifier(structure)],
              let table = members[ObjectIdentifier(structure)] else {
            return nil
        }
        let hasEntryFile = files.contains { !$0.isLibrary }
        if hasEntryFile, let ownerFile = typeFile[ObjectIdentifier(structure)], files[ownerFile].isLibrary {
            return nil
        }
        let rootFileIndex = typeFile[ObjectIdentifier(structure)] ?? 0
        let isCreatable = table.initializers.contains { initializer in
            !initializer.isPrivate && initializer.parameters.allSatisfy { $0.defaultValue != nil }
        }
        guard isCreatable else {
            report(.wrongArguments, at: at, item: "\(rootViewName) needs an initializer with no arguments")
            return nil
        }
        guard let body = table.computed["body"], body.result == .view else { return nil }
        let function = FunctionDecl(name: "rootView", position: at)
        function.result = .view
        allFunctions.append(function)
        let setup = FunctionDecl(name: "rootSetup", position: at)
        allFunctions.append(setup)
        rootSetup = setup
        let instance = Variable(name: "rootInstance", isMutable: true, type: .structure(structure), owner: main)
        instance.isFileScope = true
        instance.isGlobal = true
        let reference = Expr(.variable(instance), type: instance.type, position: at)
        function.body = [.returnValue(Expr(.call(body, [reference]), type: .view, position: at), position: at)]
        let functionScope = Scope(parent: fileScopes[rootFileIndex])
        withFileContext(rootFileIndex) {
            enqueueDeferredBody { [unowned self] in
                withFunctionContext(setup, scope: functionScope) {
                    let start = solver.variableCount
                    defer { finishStatement(typeVariablesFrom: start) }
                    isBuildingView = true
                isMakingRootInstance = true
                defer {
                    isBuildingView = false
                    isMakingRootInstance = false
                }
                if let root = try? structInitializer(structure, CallArguments(items: []), at: at),
                   (try? rejectThrowingViewInitializer(root, of: structure, at: at)) != nil {
                    setup.body = [.declare(instance, root)]
                }
            }
        }
        }
        return function
    }
}

enum IdentityKind {
    case number
    case text
    case uuid
    case date
    case caseIndex(EnumDecl)
}
