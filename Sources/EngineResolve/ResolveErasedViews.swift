import EngineDiagnostics
import EngineIR
import SwiftSyntax

let erasedViewAlternative = "constrain each type parameter in its list, with no where clause, to View or to one of Decodable, Hashable, Equatable, Identifiable and Sendable, as in struct CardList<Item: Identifiable, Row: View>: View"
private let erasedContentAlternative = "build the content with a closure that takes no parameters, as in @ViewBuilder let content: () -> Content, and pass values to the view as stored properties"
private let erasedTypeAlternative = "use the content only as a view in body, as in content() or content.padding()"
private let ownContentAlternative = "pass a view only where the generic view is created, as in Card { Text(\"a\") }; for a view with no content, write an initializer in an extension such as extension Card where Content == EmptyView"
private let builderAlternative = "mark the parameter @ViewBuilder, or give the closure a single view expression"

struct ErasedForm {
    let thunk: StructDecl
    let parameters: [TypeRef]?
}

struct SpeculativeDeclarations {
    let functionCount: Int
    let lateViewSpecializationCount: Int
}

enum ErasedArgumentMode {
    case infers
    case emptyViewOnly
    case fixed
}

extension Resolver {
    func makeErasedThunk(named name: String) -> StructDecl {
        let thunk = StructDecl(name: name)
        thunk.fields = [StructField(name: " build", isMutable: false, type: .function(parameters: [], result: .view), hasDefault: false)]
        allStructs.append(thunk)
        members[ObjectIdentifier(thunk)] = NominalMembers()
        erasedThunks.insert(ObjectIdentifier(thunk))
        return thunk
    }

    func erasedThunk(_ type: TypeRef) -> StructDecl? {
        guard !erasedThunks.isEmpty, case .structure(let structure) = solver.shallow(type),
              erasedThunks.contains(ObjectIdentifier(structure)) else { return nil }
        return structure
    }

    func isErasedView(_ type: TypeRef) -> Bool {
        erasedThunk(type) != nil
    }

    func erasedForm(_ type: TypeRef) -> ErasedForm? {
        guard !erasedThunks.isEmpty else { return nil }
        if let thunk = erasedThunk(type) { return ErasedForm(thunk: thunk, parameters: nil) }
        if case .function(let parameters, let result) = solver.shallow(type), let thunk = erasedThunk(result) {
            return ErasedForm(thunk: thunk, parameters: parameters)
        }
        return nil
    }

    func isErasedViewStruct(_ structure: StructDecl) -> Bool {
        erasedViewParameters[ObjectIdentifier(structure)] != nil
    }

    func erasableViewParameters(_ node: StructDeclSyntax) -> [String: StructDecl]? {
        guard let clause = node.genericParameterClause, let names = viewOnlyTypeParameters(clause, node.genericWhereClause) else { return nil }
        return Dictionary(uniqueKeysWithValues: names.map { ($0, makeErasedThunk(named: $0)) })
    }

    func erasableViewFunctionParameters(_ node: FunctionDeclSyntax) -> [String: TypeRef]? {
        guard importsSwiftUI, let clause = node.genericParameterClause,
              let names = viewOnlyTypeParameters(clause, node.genericWhereClause),
              !names.contains(where: declaredTypeNames.contains) else { return nil }
        return Dictionary(uniqueKeysWithValues: names.map { ($0, TypeRef.structure(makeErasedThunk(named: $0))) })
    }

    private func viewOnlyTypeParameters(_ clause: GenericParameterClauseSyntax, _ whereClause: GenericWhereClauseSyntax?) -> [String]? {
        let names = clause.parameters.map(\.name.text)
        guard Set(names).count == names.count else { return nil }
        var constrained: Set<String> = []
        for parameter in clause.parameters {
            guard parameter.attributes.isEmpty, parameter.specifier == nil else { return nil }
            if let inherited = parameter.inheritedType {
                guard text(of: inherited) == "View" else { return nil }
                constrained.insert(parameter.name.text)
            }
        }
        for requirement in whereClause?.requirements ?? [] {
            guard case .conformanceRequirement(let conformance) = requirement.requirement,
                  let subject = conformance.leftType.as(IdentifierTypeSyntax.self), subject.genericArgumentClause == nil,
                  names.contains(subject.name.text), text(of: conformance.rightType) == "View" else { return nil }
            constrained.insert(subject.name.text)
        }
        return constrained == Set(names) ? names : nil
    }

    func recordErasedCallee(_ function: FunctionDecl, infers thunks: [StructDecl]) {
        guard !thunks.isEmpty else { return }
        erasedCalleeThunks[ObjectIdentifier(function), default: []].append(contentsOf: thunks)
    }

    func recordInitializerInference(_ function: FunctionDecl, of structure: StructDecl) {
        guard let thunks = erasedViewParameters[ObjectIdentifier(structure)] else { return }
        let fixed = declaringEmptyViewSpecialization
        if let fixed {
            emptyViewFixedThunks[ObjectIdentifier(function)] = fixed
        }
        recordErasedCallee(function, infers: thunks.sorted { $0.key < $1.key }.map(\.value).filter { $0 !== fixed })
    }

    func erasedDefault(_ value: ExprSyntax, type: TypeRef, function: FunctionDecl, isViewBuilder: Bool) throws -> Expr? {
        guard let form = erasedForm(type) else { return nil }
        let uses = function.parameters.filter { erasedForm($0.variable.type)?.thunk === form.thunk }.count
        if uses > 1 {
            throw failure(.typeMismatch, at: position(of: value), item: "a default value for \(form.thunk.name), which another parameter also uses", alternative: ownContentAlternative)
        }
        return try erasedArgument(value, type: type, isBuilder: isViewBuilder, callee: function, isDefault: true)
    }

    func erasedThunks(of substitutions: [String: TypeRef]?) -> [StructDecl] {
        (substitutions ?? [:]).sorted { $0.key < $1.key }.compactMap { erasedThunk($0.value) }
    }

    func erasedViewParameter(_ name: String) -> TypeRef? {
        guard !erasedViewParameters.isEmpty else { return nil }
        for type in outerTypeChain(from: currentTypeContext()) {
            guard let identity = nominalIdentity(type), let thunk = erasedViewParameters[identity]?[name] else { continue }
            return .structure(thunk)
        }
        return nil
    }

    func requireErasablePosition(_ syntax: TypeSyntax, type: TypeRef) throws {
        guard isErasedView(type), !isErasablePosition(Syntax(syntax)) else { return }
        throw failure(.unsupportedType, at: position(of: syntax), item: "generic view content \(text(of: syntax)) inside another type", alternative: erasedTypeAlternative)
    }

    func isOpenedViewPosition(_ syntax: TypeSyntax) -> Bool {
        isResolvingParameterType && isErasablePosition(Syntax(syntax))
    }

    private func isErasablePosition(_ syntax: Syntax) -> Bool {
        if isOutermostType(syntax) { return true }
        guard let returnClause = syntax.parent?.as(ReturnClauseSyntax.self),
              let functionType = returnClause.parent?.as(FunctionTypeSyntax.self) else { return false }
        let outer = Syntax(functionType)
        if let attributed = outer.parent?.as(AttributedTypeSyntax.self) {
            return isOutermostType(Syntax(attributed))
        }
        return isOutermostType(outer)
    }

    private func isOutermostType(_ syntax: Syntax) -> Bool {
        guard let parent = syntax.parent else { return true }
        if parent.is(TypeAnnotationSyntax.self) || parent.is(FunctionParameterSyntax.self) { return true }
        if parent.is(ReturnClauseSyntax.self), parent.parent?.is(FunctionSignatureSyntax.self) == true { return true }
        return false
    }

    func openSomeView() -> TypeRef {
        let thunk = makeErasedThunk(named: "some View")
        openedSomeViewThunks.append(thunk)
        return .structure(thunk)
    }

    func rejectErasedTypeReference(_ name: String, at: Int32) throws {
        guard erasedViewParameter(name) != nil else { return }
        throw failure(.unsupportedType, at: at, item: "the type \(name) of a generic view's content", alternative: erasedTypeAlternative)
    }

    func rejectBareErasedStruct(_ name: String, _ structure: StructDecl, at: Int32) throws {
        guard isErasedViewStruct(structure), !outerTypeChain(from: currentTypeContext()).contains(.structure(structure)) else { return }
        throw failure(.unsupportedType, at: at, item: "the generic view \(name) as a type without its content type", alternative: "accept any view with some View, or create \(name) where it is placed")
    }

    func erasedFunctionType(parameters: [TypeRef], result: TypeRef, at: Int32) throws {
        if parameters.contains(where: isErasedView) {
            throw failure(.unsupportedType, at: at, item: "generic view content as a closure parameter", alternative: erasedTypeAlternative)
        }
    }

    func isEmptyViewSpecialization(_ whereClause: GenericWhereClauseSyntax, of structure: StructDecl, members: MemberBlockSyntax) -> Bool {
        emptyViewSpecializedThunk(whereClause, of: structure, members: members) != nil
    }

    func emptyViewSpecializedThunk(_ whereClause: GenericWhereClauseSyntax, of structure: StructDecl, members: MemberBlockSyntax) -> StructDecl? {
        guard let thunks = erasedViewParameters[ObjectIdentifier(structure)], whereClause.requirements.count == 1,
              case .sameTypeRequirement(let sameType)? = whereClause.requirements.first?.requirement,
              let subject = sameType.leftType.as(IdentifierTypeSyntax.self), let thunk = thunks[subject.name.text],
              case .type(let right) = sameType.rightType, text(of: right) == "EmptyView",
              members.members.allSatisfy({ $0.decl.is(InitializerDeclSyntax.self) }) else { return nil }
        return thunk
    }

    func checkErasedParameterAttributes(_ parameter: FunctionParameterSyntax, type: TypeRef) -> Bool {
        guard !parameter.attributes.isEmpty else { return false }
        if isViewBuilderAttribute(parameter.attributes), erasedForm(type)?.parameters != nil { return true }
        report(.unsupportedSyntax, at: position(of: parameter), item: "attribute \(text(of: parameter.attributes)) on a parameter", alternative: isViewBuilderAttribute(parameter.attributes) ? "put @ViewBuilder only on a closure that builds generic view content, as in @ViewBuilder content: () -> Content" : nil)
        return false
    }

    func rejectErasedViewTypeArguments(_ syntax: ExprSyntax) throws {
        guard !erasedViewParameters.isEmpty, let call = syntax.as(FunctionCallExprSyntax.self),
              let specialization = call.calledExpression.as(GenericSpecializationExprSyntax.self),
              let name = specialization.expression.as(DeclReferenceExprSyntax.self)?.baseName.text,
              mixedViewDeclarations[name] != nil || structs[name].map(isErasedViewStruct) == true else { return }
        throw failure(.unsupportedType, at: position(of: specialization), item: "\(text(of: specialization)) written with type arguments", alternative: "write \(name)(...) and let the content it is given decide its type")
    }

    func erasedArgumentMode(_ thunk: StructDecl, callee: FunctionDecl?, isDefault: Bool = false) -> ErasedArgumentMode {
        if let callee, erasedCalleeThunks[ObjectIdentifier(callee)]?.contains(where: { $0 === thunk }) == true, isDefault || !isOwnViewParameterInScope(thunk) {
            return .infers
        }
        return emptyViewFixedThunk() === thunk ? .emptyViewOnly : .fixed
    }

    private func isOwnViewParameterInScope(_ thunk: StructDecl) -> Bool {
        outerTypeChain(from: currentTypeContext()).contains { type in
            guard let identity = nominalIdentity(type) else { return false }
            return erasedViewParameters[identity]?.values.contains { $0 === thunk } == true
        }
    }

    private func emptyViewFixedThunk() -> StructDecl? {
        guard !emptyViewFixedThunks.isEmpty else { return nil }
        var function: FunctionDecl? = currentFunction
        while let current = function {
            if let thunk = emptyViewFixedThunks[ObjectIdentifier(current)] { return thunk }
            function = current.parent
        }
        return nil
    }

    func erasedArgument(_ syntax: ExprSyntax, type: TypeRef, isBuilder: Bool, callee: FunctionDecl?, isDefault: Bool = false) throws -> Expr? {
        guard let form = erasedForm(type) else { return nil }
        let mode = erasedArgumentMode(form.thunk, callee: callee, isDefault: isDefault)
        let at = position(of: syntax)
        if let reference = try erasedReference(syntax, as: type, form: form, mode: mode) {
            return reference
        }
        if let closure = syntax.as(ClosureExprSyntax.self) {
            guard let parameters = form.parameters else {
                throw failure(.typeMismatch, at: at, item: "a closure where a view of type \(form.thunk.name) is expected", alternative: "pass the view itself, or declare the property as () -> \(form.thunk.name)")
            }
            try requireConvertible(closure.statements.count == 1 ? closure.statements.first.flatMap(singleExpression) : nil, mode: mode, thunk: form.thunk, at: at)
            return try erasedContentClosure(closure, parameters: parameters, thunk: form.thunk, isBuilder: isBuilder)
        }
        guard form.parameters == nil else {
            throw failure(.typeMismatch, at: at, item: "a view where a closure that builds \(form.thunk.name) is expected", alternative: "wrap it in a closure, as in { \(text(of: syntax)) }")
        }
        try requireConvertible(syntax, mode: mode, thunk: form.thunk, at: at)
        return try viewThunk(form.thunk, at: at) { try viewExpression(syntax).expression }
    }

    func fixedErasedValue(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr? {
        guard let expected, !emptyViewFixedThunks.isEmpty, let form = erasedForm(expected), emptyViewFixedThunk() === form.thunk,
              erasedReferenceType(syntax) == nil else { return nil }
        return try erasedArgument(syntax, type: expected, isBuilder: false, callee: nil)
    }

    private func requireConvertible(_ content: ExprSyntax?, mode: ErasedArgumentMode, thunk: StructDecl, at: Int32) throws {
        switch mode {
        case .infers:
            return
        case .emptyViewOnly:
            if let content, isEmptyViewSyntax(content) { return }
            throw failure(.typeMismatch, at: at, item: "a view other than EmptyView() where \(thunk.name) is EmptyView", alternative: "pass EmptyView(), as in { EmptyView() }")
        case .fixed:
            if let content, isOwnContent(content, of: thunk) { return }
            throw failure(.typeMismatch, at: at, item: "a concrete view where the generic view's own \(thunk.name) is expected", alternative: ownContentAlternative)
        }
    }

    private func isOwnContent(_ syntax: ExprSyntax, of thunk: StructDecl) -> Bool {
        guard let type = erasedReferenceType(syntax) ?? builtContentType(syntax), let form = erasedForm(type) else { return false }
        return form.thunk === thunk && form.parameters == nil
    }

    private func isEmptyViewSyntax(_ syntax: ExprSyntax) -> Bool {
        guard let call = syntax.as(FunctionCallExprSyntax.self), call.arguments.isEmpty, call.trailingClosure == nil,
              call.additionalTrailingClosures.isEmpty else { return false }
        return call.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "EmptyView"
    }

    private func singleExpression(_ item: CodeBlockItemSyntax) -> ExprSyntax? {
        switch item.item {
        case .expr(let value):
            return value
        case .stmt(let statement):
            if let returned = statement.as(ReturnStmtSyntax.self) { return returned.expression }
            return statement.as(ExpressionStmtSyntax.self)?.expression
        default:
            return nil
        }
    }

    private func erasedReference(_ syntax: ExprSyntax, as type: TypeRef, form: ErasedForm, mode: ErasedArgumentMode) throws -> Expr? {
        guard let referenced = erasedReferenceType(syntax) ?? builtContentType(syntax), let referencedForm = erasedForm(referenced) else { return nil }
        let at = position(of: syntax)
        guard (referencedForm.parameters == nil) == (form.parameters == nil), referencedForm.parameters?.count == form.parameters?.count else {
            let item = form.parameters == nil ? "a closure that builds content where a view of type \(form.thunk.name) is expected" : "a view where a closure that builds \(form.thunk.name) is expected"
            throw failure(.typeMismatch, at: at, item: item, alternative: form.parameters == nil ? "call it, as in \(text(of: syntax))()" : "wrap it in a closure, as in { \(text(of: syntax)) }")
        }
        let value = try expression(syntax)
        guard referencedForm.thunk === form.thunk || mode == .infers else {
            throw failure(.typeMismatch, at: at, item: "content of type \(referencedForm.thunk.name) where \(form.thunk.name) is expected", alternative: ownContentAlternative)
        }
        for (given, expected) in zip(referencedForm.parameters ?? [], form.parameters ?? []) where !solver.unify(given, expected) {
            throw failure(.typeMismatch, at: at, item: "\(text(of: syntax)) of type \(solver.describe(referenced)) where \(solver.describe(type)) is expected", alternative: "pass a closure whose parameters have the types \(solver.describe(type)) takes")
        }
        return Expr(value.kind, type: type, position: value.position)
    }

    func erasedReferenceType(_ syntax: ExprSyntax) -> TypeRef? {
        guard !erasedThunks.isEmpty else { return nil }
        if let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            switch lookup(reference.baseName.text) {
            case .variable(let variable)?: return erasedForm(variable.type) == nil ? nil : variable.type
            case .selfMember?: return erasedFieldType(reference.baseName.text)
            default: return nil
            }
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
           member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "self" {
            return erasedFieldType(member.declName.baseName.text)
        }
        return nil
    }

    private func builtContentType(_ syntax: ExprSyntax) -> TypeRef? {
        guard let call = syntax.as(FunctionCallExprSyntax.self), call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty,
              let builder = erasedReferenceType(call.calledExpression), let form = erasedForm(builder), form.parameters != nil else { return nil }
        return .structure(form.thunk)
    }

    private func erasedFieldType(_ name: String) -> TypeRef? {
        guard case .variable(let selfVariable)? = lookup("self"), case .structure(let structure) = solver.shallow(selfVariable.type),
              let field = structure.fields.first(where: { $0.name == name }), erasedForm(field.type) != nil else { return nil }
        return field.type
    }

    func checkErasedInference(_ function: FunctionDecl, at: Int32) throws {
        guard let thunks = erasedCalleeThunks[ObjectIdentifier(function)] else { return }
        for thunk in thunks {
            let uses = function.parameters.filter { erasedForm($0.variable.type)?.thunk === thunk }.count
            if uses == 0 {
                throw failure(.wrongArguments, at: at, item: "generic parameter \(thunk.name) of \(function.name) could not be inferred", alternative: "give the initializer a parameter of type \(thunk.name) or () -> \(thunk.name), or write an initializer in extension where \(thunk.name) == EmptyView")
            }
            if uses > 1 {
                throw failure(.wrongArguments, at: at, item: "generic parameter \(thunk.name) given by \(uses) arguments of \(function.name)", alternative: "give each piece of content its own type parameter, as in struct Pair<Leading: View, Trailing: View>")
            }
        }
    }

    func erasedViewPlacement(_ syntax: ExprSyntax) throws -> Expr? {
        guard !erasedThunks.isEmpty else { return nil }
        if let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base, erasedReferenceType(base).map(isErasedView) == true {
            throw failure(.unsupportedMember, at: position(of: member.declName), item: "\(member.declName.baseName.text) of generic view content", alternative: erasedTypeAlternative)
        }
        if let referenced = erasedReferenceType(syntax), let form = erasedForm(referenced), form.parameters != nil {
            throw failure(.typeMismatch, at: position(of: syntax), item: "\(text(of: syntax)), a closure that builds content, placed without calling it", alternative: "call it, as in \(text(of: syntax))()")
        }
        guard isErasedPlacementSyntax(syntax) else { return nil }
        let value = try expression(syntax)
        guard isErasedView(value.type) else { return nil }
        return placedErasedView(value, at: position(of: syntax))
    }

    func isViewThunk(_ function: FunctionDecl) -> Bool {
        viewThunkFunctions.contains(ObjectIdentifier(function))
    }

    func speculativeDeclarations() -> SpeculativeDeclarations {
        SpeculativeDeclarations(functionCount: allFunctions.count, lateViewSpecializationCount: lateViewSpecializations.count)
    }

    func rollBack(_ declarations: SpeculativeDeclarations) {
        let dropsViewSpecializations = lateViewSpecializations.count > declarations.lateViewSpecializationCount
        if dropsViewSpecializations {
            forgetLateViewSpecializations(after: declarations.lateViewSpecializationCount)
        }
        for function in allFunctions[declarations.functionCount...] {
            if dropsViewSpecializations {
                rolledBackFunctions.insert(ObjectIdentifier(function))
            }
            viewThunkFunctions.remove(ObjectIdentifier(function))
            closureSyntaxes[ObjectIdentifier(function)] = nil
            if let (template, key) = functionSpecializationKeys.removeValue(forKey: ObjectIdentifier(function)) {
                template.specializations[key] = nil
                rolledBackFunctions.insert(ObjectIdentifier(function))
            }
        }
        allFunctions.removeSubrange(declarations.functionCount...)
    }

    private func placedErasedView(_ value: Expr, at: Int32) -> Expr {
        let build = Expr(.field(value, 0), type: .function(parameters: [], result: .view), position: at)
        nextViewSite += 1
        return Expr(.viewScope(site: nextViewSite, Expr(.closureCall(build, []), type: .view, position: at)), type: .view, position: at)
    }

    private func viewThunk(_ thunk: StructDecl, at: Int32, _ build: () throws -> Expr) throws -> Expr {
        let function = FunctionDecl(name: "content", position: at)
        function.parent = currentFunction
        function.result = .view
        allFunctions.append(function)
        viewThunkFunctions.insert(ObjectIdentifier(function))
        try withClosureContext(function, scope: Scope(parent: scope)) {
            let wasBuildingView = isBuildingView
            isBuildingView = true
            defer { isBuildingView = wasBuildingView }
            function.body = [.returnValue(try build(), position: at)]
        }
        let closure = Expr(.closure(function), type: function.functionType, position: at)
        return Expr(.structInit(thunk, [closure]), type: .structure(thunk), position: at)
    }

    private func erasedContentClosure(_ node: ClosureExprSyntax, parameters: [TypeRef], thunk: StructDecl, isBuilder: Bool) throws -> Expr {
        let at = position(of: node)
        if let signature = node.signature, signature.returnClause != nil || signature.effectSpecifiers != nil || signature.attributes.count > 0 {
            throw failure(.unsupportedSyntax, at: position(of: signature), item: "generic view content closure with a signature \(text(of: signature))", alternative: erasedContentAlternative)
        }
        let function = FunctionDecl(name: "content", position: at)
        function.parent = currentFunction
        allFunctions.append(function)
        viewThunkFunctions.insert(ObjectIdentifier(function))
        let closureScope = Scope(parent: scope)
        try fillClosureSignature(node, of: function, parameters, scope: closureScope)
        function.result = .structure(thunk)
        try withClosureContext(function, scope: closureScope) {
            let content = try viewThunk(thunk, at: at) {
                isBuilder ? try builtContent(node.statements, at: at) : try singleContent(node, at: at)
            }
            function.body = [.returnValue(content, position: at)]
        }
        return Expr(.closure(function), type: function.functionType, position: at)
    }

    private func singleContent(_ node: ClosureExprSyntax, at: Int32) throws -> Expr {
        guard node.statements.count == 1, let item = node.statements.first, let value = singleExpression(item) else {
            throw failure(.typeMismatch, at: at, item: "a content closure with \(node.statements.count) statements for a parameter without @ViewBuilder", alternative: builderAlternative)
        }
        if value.is(IfExprSyntax.self) || value.is(SwitchExprSyntax.self) {
            throw failure(.unsupportedSyntax, at: position(of: value), item: "if or switch in a content closure for a parameter without @ViewBuilder", alternative: builderAlternative)
        }
        return try viewExpression(value).expression
    }

    private func builtContent(_ statements: CodeBlockItemListSyntax, at: Int32) throws -> Expr {
        let children = try viewBuilderChildren(statements)
        if children.count == 1 { return children[0] }
        return groupedChildren(children, at: at)
    }

    private func isErasedPlacementSyntax(_ syntax: ExprSyntax) -> Bool {
        if let call = syntax.as(FunctionCallExprSyntax.self) {
            guard call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty else { return false }
            return erasedReferenceType(call.calledExpression) != nil
        }
        return erasedReferenceType(syntax) != nil
    }
}
