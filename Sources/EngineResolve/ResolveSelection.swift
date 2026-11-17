import EngineDiagnostics
import EngineIR
import SwiftSyntax

let tagAPI = -28
let implicitTagAPI = -29
let pickerAPI = -30
let selectionListAPI = -34

enum SelectionContextField: Int, CaseIterable {
    case owner
    case values
    case select
}

final class SelectionContext {
    let declaration: StructDecl
    let variable: Variable
    let valueType: TypeRef

    init(declaration: StructDecl, variable: Variable, valueType: TypeRef) {
        self.declaration = declaration
        self.variable = variable
        self.valueType = valueType
    }

    func type(of field: SelectionContextField) -> TypeRef {
        declaration.fields[field.rawValue].type
    }
}

final class SelectionEnvironment {
    let activeOwner: Variable
    let ownerCounter: Variable
    var contexts: [TypeRef: SelectionContext] = [:]
    var declarations: [Stmt] = []
    var functions: [FunctionDecl] = []

    init(main: FunctionDecl) {
        activeOwner = Variable(name: "selection.activeOwner", isMutable: true, type: .int, owner: main)
        ownerCounter = Variable(name: "selection.owners", isMutable: true, type: .int, owner: main)
        for variable in [activeOwner, ownerCounter] {
            variable.isGlobal = true
            variable.isFileScope = true
        }
    }
}

let selectionValueTypes = "an Int, a Double, a String, a Bool, a UUID, an enum, a struct that declares Hashable without its own ==, or an optional of one of them"
private let pickerAlternative = "write Picker(\"Title\", selection: $value) { Text(\"A\").tag(0) } or Picker(selection: $value) { ... } label: { Text(\"Title\") }"
private let inactiveOwner = -1

extension Resolver {
    var selectionEnvironment: SelectionEnvironment {
        if let selection { return selection }
        let made = SelectionEnvironment(main: main)
        made.declarations = [
            .declare(made.activeOwner, selectionInteger(0, 0)),
            .declare(made.ownerCounter, selectionInteger(0, 0)),
        ]
        selection = made
        return made
    }

    var programUsesSelection: Bool {
        source.withContiguousStorageIfAvailable { bytes in
            contains(Array("Picker".utf8), in: bytes) || contains(Array("selection:".utf8), in: bytes)
        } ?? true
    }

    private func contains(_ word: [UInt8], in bytes: UnsafeBufferPointer<UInt8>) -> Bool {
        guard let first = word.first, bytes.count >= word.count else { return false }
        var index = 0
        let last = bytes.count - word.count
        while index <= last {
            if bytes[index] == first, word.indices.allSatisfy({ bytes[index + $0] == word[$0] }) {
                return true
            }
            index += 1
        }
        return false
    }

    func finishSelection() {
        guard let selection else { return }
        main.body = selection.declarations + main.body
        allFunctions += selection.functions
    }

    func isSelectionValue(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .string, .bool, .uuid:
            return true
        case .enumeration(let enumeration) where !enumeration.hasPayloads:
            return true
        case .enumeration(let enumeration):
            return isSynthesizedHashable(.enumeration(enumeration), identity: ObjectIdentifier(enumeration))
        case .structure(let structure):
            return isSynthesizedHashable(.structure(structure), identity: ObjectIdentifier(structure))
        case .optional(let wrapped):
            if case .optional = solver.shallow(wrapped) { return false }
            return isSelectionValue(wrapped)
        default:
            return false
        }
    }

    func isSynthesizedHashable(_ type: TypeRef, identity: ObjectIdentifier) -> Bool {
        guard equatableDeclarations[identity]?.requiresHashable == true, customOperator("==", on: type) == nil else { return false }
        return equalityProblem(of: type, operatorName: "==") == nil
    }

    func selectionContext(for type: TypeRef) -> SelectionContext {
        let environment = selectionEnvironment
        let resolved = solver.shallow(type)
        if let known = environment.contexts[resolved] { return known }
        let declaration = StructDecl(name: "SelectionContext")
        let selectType = TypeRef.function(parameters: [resolved], result: .void)
        declaration.fields = [
            StructField(name: "owner", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "values", isMutable: false, type: .array(resolved), hasDefault: false),
            StructField(name: "select", isMutable: false, type: selectType, hasDefault: false),
        ]
        let variable = Variable(name: "selection.\(environment.contexts.count)", isMutable: true, type: .structure(declaration), owner: main)
        variable.isGlobal = true
        variable.isFileScope = true
        let ignore = FunctionDecl(name: "ignoreSelection", position: 0)
        ignore.parent = main
        ignore.result = .void
        let parameter = Variable(name: "", isMutable: false, type: resolved, owner: ignore)
        ignore.parameters = [Parameter(label: nil, variable: parameter, defaultValue: nil)]
        environment.functions.append(ignore)
        let inactive = Expr(
            .structInit(declaration, [
                selectionInteger(inactiveOwner, 0),
                Expr(.arrayLiteral([]), type: .array(resolved), position: 0),
                Expr(.closure(ignore), type: ignore.functionType, position: 0),
            ]),
            type: .structure(declaration),
            position: 0
        )
        environment.declarations.append(.declare(variable, inactive))
        let context = SelectionContext(declaration: declaration, variable: variable, valueType: resolved)
        environment.contexts[resolved] = context
        return context
    }

    func picker(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        var arguments = call.arguments.map { (label: $0.label?.text, syntax: $0.expression) }
        var content = call.trailingClosure
        if content == nil, let last = arguments.last, last.label == "content", let closure = last.syntax.as(ClosureExprSyntax.self) {
            content = closure
            arguments.removeLast()
        }
        var labelClosure: ClosureExprSyntax?
        for extra in call.additionalTrailingClosures {
            guard extra.label.text == "label", labelClosure == nil else {
                throw failure(.unsupportedMember, at: position(of: extra), item: "Picker(\(extra.label.text):)", alternative: pickerAlternative)
            }
            labelClosure = extra.closure
        }
        guard let content, content.signature == nil else {
            throw failure(.unsupportedSyntax, at: at, item: "Picker without a content closure", alternative: pickerAlternative)
        }
        var title: ExprSyntax?
        var selectionSyntax: ExprSyntax?
        for argument in arguments {
            switch argument.label {
            case nil where title == nil && selectionSyntax == nil:
                title = argument.syntax
            case "selection"? where selectionSyntax == nil:
                selectionSyntax = argument.syntax
            default:
                throw failure(.unsupportedMember, at: position(of: argument.syntax), item: "Picker(\(argument.label ?? "_"):)", alternative: pickerAlternative)
            }
        }
        guard let selectionSyntax else {
            throw failure(.unsupportedSyntax, at: at, item: "Picker without selection:", alternative: pickerAlternative)
        }
        guard (title == nil) != (labelClosure == nil) else {
            throw failure(.unsupportedSyntax, at: at, item: "Picker arguments", alternative: pickerAlternative)
        }
        let binding = try expression(selectionSyntax)
        guard case .stateBox(let valueType) = solver.shallow(binding.type), isSelectionValue(valueType) else {
            if solver.isPoisoned(binding.type) { throw ResolveAbort() }
            if case .stateBox(let valueType) = solver.shallow(binding.type), solver.isPoisoned(valueType) { throw ResolveAbort() }
            throw failure(
                .unsupportedType,
                at: position(of: selectionSyntax),
                item: "Picker selection \(text(of: selectionSyntax)) of type \(solver.describe(binding.type))",
                alternative: "select \(selectionValueTypes) through a binding such as $value"
            )
        }
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        let label: Expr
        if let title {
            if isTextValueSyntax(title) {
                throw failure(.typeMismatch, at: position(of: title), item: "Picker title \(text(of: title)), which is a Text", alternative: "pass a string, or write the Text in label: { }")
            }
            label = childrenList([try titleText(title, owner: "Picker", at: position(of: title))], at: at)
        } else if let labelClosure {
            guard labelClosure.signature == nil else {
                throw failure(.unsupportedSyntax, at: position(of: labelClosure), item: "Picker label with parameters", alternative: pickerAlternative)
            }
            label = childrenList(try viewBuilderChildren(labelClosure.statements), at: at)
        } else {
            throw ResolveAbort()
        }
        return try selectionContainer(binding: binding, valueType: valueType, at: at) { _ in
            let views = childrenList(try self.viewBuilderChildren(content.statements), at: at)
            self.nextPickerIdentity += 1
            return Expr(.view(api: pickerAPI, arguments: [label, views, self.selectionInteger(self.nextPickerIdentity, at)]), type: .view, position: at)
        }
    }

    func selectionList(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let alternative = "write List(selection: $selected) { ... } or List(items, selection: $selected) { item in ... } with an optional selection"
        guard let selectionArgument = call.arguments.first(where: { $0.label?.text == "selection" }) else { throw ResolveAbort() }
        let binding = try expression(selectionArgument.expression)
        if case .stateBox(let bound) = solver.shallow(binding.type), case .sequence(.set, let valueType) = solver.shallow(bound) {
            guard isSelectionValue(valueType), !isOptional(valueType) else {
                if solver.isPoisoned(valueType) { throw ResolveAbort() }
                throw failure(
                    .unsupportedType,
                    at: position(of: selectionArgument.expression),
                    item: "List selection \(text(of: selectionArgument.expression)) of type \(solver.describe(binding.type))",
                    alternative: "select rows through a binding to a Set of an Int, a Double, a String, a Bool, a UUID, an enum, or a struct that declares Hashable without its own =="
                )
            }
            return try selectionListOfSet(call, binding: binding, valueType: valueType, at: at)
        }
        guard case .stateBox(let bound) = solver.shallow(binding.type), case .optional(let valueType) = solver.shallow(bound), isSelectionValue(valueType) else {
            if solver.isPoisoned(binding.type) { throw ResolveAbort() }
            if case .stateBox(let bound) = solver.shallow(binding.type), solver.isPoisoned(bound) { throw ResolveAbort() }
            throw failure(
                .unsupportedType,
                at: position(of: selectionArgument.expression),
                item: "List selection \(text(of: selectionArgument.expression)) of type \(solver.describe(binding.type))",
                alternative: "select one row through a binding to an optional of \(selectionValueTypes), or several through a binding to a Set of one of them"
            )
        }
        let others = call.arguments.filter { $0.label?.text != "selection" }
        let overData = others.first.map { $0.label == nil } ?? false
        if !overData, let extra = others.first {
            throw failure(.unsupportedMember, at: position(of: extra), item: "List(\(extra.label?.text ?? "_"):selection:)", alternative: alternative)
        }
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        let list = try withSelectionListType(valueType) { try selectionListContainer(call, binding: binding, valueType: valueType, overData: overData, alternative: alternative, at: at) }
        return list
    }

    private func selectionListOfSet(_ call: FunctionCallExprSyntax, binding: Expr, valueType: TypeRef, at: Int32) throws -> Expr {
        let alternative = "write List(selection: $selected) { ... } or List(items, selection: $selected) { item in ... } with a Set selection"
        let others = call.arguments.filter { $0.label?.text != "selection" }
        let overData = others.first.map { $0.label == nil } ?? false
        if !overData, let extra = others.first {
            throw failure(.unsupportedMember, at: position(of: extra), item: "List(\(extra.label?.text ?? "_"):selection:)", alternative: alternative)
        }
        viewDepth += 1
        defer { viewDepth -= 1 }
        guard viewDepth <= maximumViewDepth else {
            throw failure(.unsupportedSyntax, at: at, item: "view expression is nested too deeply")
        }
        return try withSelectionListType(valueType) {
            try selectionListContainer(call, binding: binding, valueType: valueType, overData: overData, alternative: alternative, selectsMany: true, at: at)
        }
    }

    private func selectionListContainer(
        _ call: FunctionCallExprSyntax,
        binding: Expr,
        valueType: TypeRef,
        overData: Bool,
        alternative: String,
        selectsMany: Bool = false,
        at: Int32
    ) throws -> Expr {
        try selectionContainer(binding: binding, valueType: valueType, wrapsOptional: !selectsMany, selectsMany: selectsMany, at: at) { bound in
            let rows: Expr
            if overData {
                rows = childrenList([try self.forEachView(call, name: "List", ignoring: "selection", at: at)], at: at)
            } else {
                guard let content = call.trailingClosure, content.signature == nil, call.additionalTrailingClosures.isEmpty else {
                    throw self.failure(.unsupportedSyntax, at: at, item: "List(selection:) without a content closure", alternative: alternative)
                }
                rows = self.childrenList(try self.viewBuilderChildren(content.statements), at: at)
            }
            let clear = self.selectionClosure(named: "clearSelection", parameters: [], capturing: [bound], at: at) { _ in
                if selectsMany {
                    let elements = Expr(.bindingValue(self.selectionRead(bound, at)), type: .array(valueType), position: at)
                    return [.expression(Expr(.builtin(.arrayRemoveAll, [elements]), type: .void, position: at))]
                }
                return [.assign(target: Expr(.bindingValue(self.selectionRead(bound, at)), type: .optional(valueType), position: at), value: Expr(.nilLiteral, type: .optional(valueType), position: at), position: at)]
            }
            self.nextPickerIdentity += 1
            let node = Expr(
                .view(api: selectionListAPI, arguments: [rows, clear, self.selectionInteger(self.nextPickerIdentity, at), self.selectionFlag(selectsMany, at), self.selectionFlag(isInSplitColumn && !selectsMany, at)]),
                type: .view,
                position: at
            )
            return self.insideList(node, at: at)
        }
    }

    func selectionContainer(binding: Expr, valueType: TypeRef, wrapsOptional: Bool = false, selectsMany: Bool = false, at: Int32, build: (Variable) throws -> Expr) throws -> Expr {
        let environment = selectionEnvironment
        let context = selectionContext(for: valueType)
        let boundValue = selectionLocal(binding.type)
        internalBindingLocals.insert(ObjectIdentifier(boundValue))
        let owner = selectionLocal(.int)
        let saved = selectionLocal(context.variable.type)
        let savedOwner = selectionLocal(.int)
        let boundType: TypeRef = wrapsOptional ? .optional(context.valueType) : selectsMany ? setType(of: context.valueType) : context.valueType
        let select = selectionClosure(named: "select", parameters: [context.valueType], capturing: [boundValue], at: at) { parameters in
            if selectsMany {
                let elements = Expr(.bindingValue(self.selectionRead(boundValue, at)), type: .array(context.valueType), position: at)
                let missing = self.isAbsent(self.hashedIndex(in: elements, element: context.valueType, of: self.selectionRead(parameters[0], at), keyed: false, at: at), at: at)
                let elementsAgain = Expr(.bindingValue(self.selectionRead(boundValue, at)), type: .array(context.valueType), position: at)
                let append = Expr(.builtin(.arrayAppend, [elementsAgain, self.selectionRead(parameters[0], at)]), type: .void, position: at)
                return [.ifElse([.boolean(missing)], then: [.expression(append)], otherwise: [])]
            }
            let written = wrapsOptional
                ? Expr(.optionalWrap(self.selectionRead(parameters[0], at)), type: boundType, position: at)
                : self.selectionRead(parameters[0], at)
            return [.assign(target: Expr(.bindingValue(self.selectionRead(boundValue, at)), type: boundType, position: at), value: written, position: at)]
        }
        let current = Expr(.bindingValue(selectionRead(boundValue, at)), type: boundType, position: at)
        let values: Expr
        if selectsMany {
            values = retyped(Expr(.bindingValue(selectionRead(boundValue, at)), type: .array(context.valueType), position: at), as: .array(context.valueType))
        } else if wrapsOptional {
            let collected = selectionLocal(.array(context.valueType), isMutable: true)
            let unwrapped = selectionLocal(context.valueType)
            let append = Expr(.builtin(.arrayAppend, [selectionRead(collected, at), selectionRead(unwrapped, at)]), type: .void, position: at)
            values = Expr(
                .viewStatements([
                    .assign(target: selectionRead(collected, at), value: Expr(.arrayLiteral([]), type: .array(context.valueType), position: at), position: at),
                    .ifElse([.optionalBinding(unwrapped, current)], then: [.expression(append)], otherwise: []),
                ], result: collected),
                type: .array(context.valueType),
                position: at
            )
        } else {
            values = Expr(.arrayLiteral([current]), type: .array(context.valueType), position: at)
        }
        let active = Expr(
            .structInit(context.declaration, [selectionRead(owner, at), values, select]),
            type: .structure(context.declaration),
            position: at
        )
        let counter = selectionRead(environment.ownerCounter, at)
        let before: [Stmt] = [
            .declare(boundValue, binding),
            .compoundAssign(.add, target: counter, value: selectionInteger(1, at), position: at),
            .declare(owner, selectionRead(environment.ownerCounter, at)),
            .declare(saved, selectionRead(context.variable, at)),
            .declare(savedOwner, selectionRead(environment.activeOwner, at)),
            .assign(target: selectionRead(context.variable, at), value: active, position: at),
            .assign(target: selectionRead(environment.activeOwner, at), value: selectionRead(owner, at), position: at),
        ]
        let node = try build(boundValue)
        let built = selectionLocal(.view, isMutable: true)
        let after: [Stmt] = [
            .assign(target: selectionRead(built, at), value: node, position: at),
            .assign(target: selectionRead(context.variable, at), value: selectionRead(saved, at), position: at),
            .assign(target: selectionRead(environment.activeOwner, at), value: selectionRead(savedOwner, at), position: at),
        ]
        return Expr(.viewStatements(before + after, result: built), type: .view, position: at)
    }

    func taggedView(receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        let alternative = "write .tag(value), or .tag(value, includeOptional: false)"
        guard call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty, let first = call.arguments.first, first.label == nil,
              call.arguments.count <= 2 else {
            throw failure(.unsupportedMember, at: at, item: "arguments of tag", alternative: alternative)
        }
        var includeOptional = true
        if let second = call.arguments.dropFirst().first {
            guard second.label?.text == "includeOptional", let flag = second.expression.as(BooleanLiteralExprSyntax.self) else {
                throw failure(.unsupportedMember, at: position(of: second), item: "tag(\(second.label?.text ?? "_"): \(text(of: second.expression)))", alternative: alternative)
            }
            includeOptional = flag.literal.tokenKind == .keyword(.true)
        }
        let value = try navigationValue(first.expression)
        let type = solver.shallow(value.type)
        if solver.isPoisoned(type) { throw ResolveAbort() }
        guard isTagValue(type) else {
            throw failure(
                .unsupportedType,
                at: position(of: first.expression),
                item: "tag of type \(solver.describe(type))",
                alternative: "tag views with \(selectionValueTypes)"
            )
        }
        return tagNode(api: tagAPI, subject: receiver, value: value, includeOptional: includeOptional, at: at)
    }

    private func isTagValue(_ type: TypeRef) -> Bool {
        if isSelectionValue(type) { return true }
        switch solver.shallow(type) {
        case .structure(let structure):
            return equatableDeclarations[ObjectIdentifier(structure)]?.requiresHashable == true
        case .enumeration(let enumeration) where enumeration.hasPayloads:
            return equatableDeclarations[ObjectIdentifier(enumeration)]?.requiresHashable == true
        case .optional(let wrapped):
            return isTagValue(wrapped)
        default:
            return isSelectionValue(type)
        }
    }

    func implicitlyTagged(_ rows: [Expr], id: Expr, at: Int32) -> [Expr] {
        guard usesSelection, !isBuildingChart else { return rows }
        return [tagNode(api: implicitTagAPI, subject: childrenList(rows, at: at), value: id, includeOptional: false, at: at)]
    }

    func tagNode(api: Int, subject: Expr, value: Expr, includeOptional: Bool, drawsAsLink: Bool = false, at: Int32) -> Expr {
        let type = solver.shallow(value.type)
        let subjectLocal = selectionLocal(subject.type)
        var statements: [Stmt] = [.declare(subjectLocal, subject)]
        let result = selectionLocal(.view, isMutable: true)
        guard isSelectionValue(type) else {
            statements.append(.expression(value))
            let node = Expr(.view(api: api, arguments: [selectionRead(subjectLocal, at), selectionFlag(false, at), selectionFlag(false, at), nil]), type: .view, position: at)
            statements.append(.assign(target: selectionRead(result, at), value: node, position: at))
            return Expr(.viewStatements(statements, result: result), type: .view, position: at)
        }
        let environment = selectionEnvironment
        var contexts: [(context: SelectionContext, wraps: Bool)] = [(selectionContext(for: type), false)]
        if includeOptional, !isOptional(type) {
            contexts.append((selectionContext(for: .optional(type)), true))
        }
        let tagValue = selectionLocal(type)
        statements.append(.declare(tagValue, value))
        var locals: [Variable] = []
        var actives: [Variable] = []
        for (context, _) in contexts {
            let local = selectionLocal(context.variable.type)
            let active = selectionLocal(.bool)
            let owner = Expr(.field(selectionRead(local, at), SelectionContextField.owner.rawValue), type: .int, position: at)
            statements.append(.declare(local, selectionRead(context.variable, at)))
            statements.append(.declare(active, Expr(.comparison(.equal, owner, selectionRead(environment.activeOwner, at)), type: .bool, position: at)))
            locals.append(local)
            actives.append(active)
        }
        func offered(_ index: Int) -> Expr {
            let read = selectionRead(tagValue, at)
            return contexts[index].wraps ? Expr(.optionalWrap(read), type: contexts[index].context.valueType, position: at) : read
        }
        var isTagged = selectionRead(actives[0], at)
        var isSelected: Expr?
        for index in contexts.indices {
            if index > 0 {
                isTagged = Expr(.logicalOr(isTagged, selectionRead(actives[index], at)), type: .bool, position: at)
            }
            let context = contexts[index].context
            let values = Expr(.field(selectionRead(locals[index], at), SelectionContextField.values.rawValue), type: context.type(of: .values), position: at)
            let matches = Expr(.builtin(.arrayContains, [values, offered(index)]), type: .bool, position: at)
            let selected = Expr(.logicalAnd(selectionRead(actives[index], at), matches), type: .bool, position: at)
            isSelected = isSelected.map { Expr(.logicalOr($0, selected), type: .bool, position: at) } ?? selected
        }
        let action = selectionClosure(named: "tag", parameters: [], capturing: [tagValue] + locals + actives, at: at) { _ in
            var otherwise: [Stmt] = []
            for index in contexts.indices.reversed() {
                let context = contexts[index].context
                let select = Expr(.field(self.selectionRead(locals[index], at), SelectionContextField.select.rawValue), type: context.type(of: .select), position: at)
                let call = Stmt.expression(Expr(.closureCall(select, [offered(index)]), type: .void, position: at))
                otherwise = [.ifElse([.boolean(self.selectionRead(actives[index], at))], then: [call], otherwise: otherwise)]
            }
            return otherwise
        }
        let tagged = selectionLocal(.bool)
        statements.append(.declare(tagged, isTagged))
        let activeNode = Expr(
            .view(api: api, arguments: [selectionRead(subjectLocal, at), selectionFlag(true, at), isSelected ?? selectionFlag(false, at), action] + (drawsAsLink ? [selectionFlag(true, at)] : [])),
            type: .view,
            position: at
        )
        let inactiveNode = Expr(
            .view(api: api, arguments: [selectionRead(subjectLocal, at), selectionFlag(false, at), selectionFlag(false, at), nil]),
            type: .view,
            position: at
        )
        statements.append(.ifElse(
            [.boolean(selectionRead(tagged, at))],
            then: [.assign(target: selectionRead(result, at), value: activeNode, position: at)],
            otherwise: [.assign(target: selectionRead(result, at), value: inactiveNode, position: at)]
        ))
        return Expr(.viewStatements(statements, result: result), type: .view, position: at)
    }

    private func isOptional(_ type: TypeRef) -> Bool {
        if case .optional = solver.shallow(type) { return true }
        return false
    }

    func selectionLocal(_ type: TypeRef, isMutable: Bool = false) -> Variable {
        Variable(name: "", isMutable: isMutable, type: type, owner: currentFunction)
    }

    func selectionClosure(
        named name: String,
        parameters: [TypeRef],
        result: TypeRef = .void,
        capturing captured: [Variable],
        at: Int32,
        body: ([Variable]) -> [Stmt]
    ) -> Expr {
        navigationClosure(named: name, parameters: parameters, result: result, capturing: captured, at: at, body: body)
    }

    func selectionRead(_ variable: Variable, _ at: Int32) -> Expr {
        Expr(.variable(variable), type: variable.type, position: at)
    }

    func selectionInteger(_ value: Int, _ at: Int32) -> Expr {
        Expr(.integerLiteral(value, Double(value)), type: .int, position: at)
    }

    func selectionFlag(_ value: Bool, _ at: Int32) -> Expr {
        Expr(.boolLiteral(value), type: .bool, position: at)
    }
}
