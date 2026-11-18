import EngineDiagnostics
import EngineIR
import SwiftSyntax

let erasedViewTypeName = "some View"
let erasedViewAlternative = "give the generic view only View type parameters, as in struct Card<Content: View>: View with @ViewBuilder let content: () -> Content, and give its values concrete types"
private let erasedContentAlternative = "build the content with a closure that takes no parameters, as in @ViewBuilder let content: () -> Content, and pass values to the view as stored properties"
private let erasedTypeAlternative = "use the content only as a view in body, as in content() or content.padding()"

final class ErasedViewTypes {
    let thunk: StructDecl

    init() {
        thunk = StructDecl(name: erasedViewTypeName)
        thunk.fields = [StructField(name: " build", isMutable: false, type: .function(parameters: [], result: .view), hasDefault: false)]
    }
}

extension Resolver {
    var erasedViews: ErasedViewTypes {
        if let erasedViewTypes { return erasedViewTypes }
        let made = ErasedViewTypes()
        erasedViewTypes = made
        allStructs.append(made.thunk)
        members[ObjectIdentifier(made.thunk)] = NominalMembers()
        return made
    }

    var erasedViewType: TypeRef { .structure(erasedViews.thunk) }

    func isErasedView(_ type: TypeRef) -> Bool {
        guard let erasedViewTypes, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === erasedViewTypes.thunk
    }

    func isErasedViewStruct(_ structure: StructDecl) -> Bool {
        erasedViewParameterNames[ObjectIdentifier(structure)] != nil
    }

    func erasableViewParameters(_ node: StructDeclSyntax) -> Set<String>? {
        guard let clause = node.genericParameterClause else { return nil }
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
        for requirement in node.genericWhereClause?.requirements ?? [] {
            guard case .conformanceRequirement(let conformance) = requirement.requirement,
                  let subject = conformance.leftType.as(IdentifierTypeSyntax.self), subject.genericArgumentClause == nil,
                  names.contains(subject.name.text), text(of: conformance.rightType) == "View" else { return nil }
            constrained.insert(subject.name.text)
        }
        return constrained == Set(names) ? constrained : nil
    }

    func erasableViewFunctionParameters(_ node: FunctionDeclSyntax) -> [String: TypeRef]? {
        guard importsSwiftUI, let clause = node.genericParameterClause else { return nil }
        let names = clause.parameters.map(\.name.text)
        guard Set(names).count == names.count, !names.contains(where: declaredTypeNames.contains) else { return nil }
        var constrained: Set<String> = []
        for parameter in clause.parameters {
            guard parameter.attributes.isEmpty, parameter.specifier == nil else { return nil }
            if let inherited = parameter.inheritedType {
                guard text(of: inherited) == "View" else { return nil }
                constrained.insert(parameter.name.text)
            }
        }
        for requirement in node.genericWhereClause?.requirements ?? [] {
            guard case .conformanceRequirement(let conformance) = requirement.requirement,
                  let subject = conformance.leftType.as(IdentifierTypeSyntax.self), subject.genericArgumentClause == nil,
                  names.contains(subject.name.text), text(of: conformance.rightType) == "View" else { return nil }
            constrained.insert(subject.name.text)
        }
        guard constrained == Set(names) else { return nil }
        return Dictionary(uniqueKeysWithValues: names.map { ($0, erasedViewType) })
    }

    func erasedViewParameter(_ name: String) -> TypeRef? {
        guard !erasedViewParameterNames.isEmpty else { return nil }
        for type in outerTypeChain(from: currentTypeContext()) {
            guard let identity = nominalIdentity(type), erasedViewParameterNames[identity]?.contains(name) == true else { continue }
            return erasedViewType
        }
        return nil
    }

    func rejectErasedTypeReference(_ name: String, at: Int32) throws {
        guard erasedViewParameter(name) != nil else { return }
        throw failure(.unsupportedType, at: at, item: "the type \(name) of a generic view's content", alternative: erasedTypeAlternative)
    }

    func plainContentType(_ syntax: TypeSyntax) throws -> TypeRef {
        let type = try resolveType(syntax)
        if isErasedView(type) {
            throw failure(.unsupportedType, at: position(of: syntax), item: "generic view content \(text(of: syntax)) inside an array, optional or dictionary", alternative: erasedTypeAlternative)
        }
        return type
    }

    func erasedFunctionType(parameters: [TypeRef], result: TypeRef, at: Int32) throws -> TypeRef? {
        guard isErasedView(result) else { return nil }
        guard parameters.isEmpty else {
            throw failure(.unsupportedType, at: at, item: "generic view content built from parameters", alternative: erasedContentAlternative)
        }
        return result
    }

    func isEmptyViewSpecialization(_ whereClause: GenericWhereClauseSyntax, of structure: StructDecl, members: MemberBlockSyntax) -> Bool {
        guard let names = erasedViewParameterNames[ObjectIdentifier(structure)], whereClause.requirements.count == 1,
              case .sameTypeRequirement(let sameType)? = whereClause.requirements.first?.requirement,
              let subject = sameType.leftType.as(IdentifierTypeSyntax.self), names.contains(subject.name.text),
              case .type(let right) = sameType.rightType, text(of: right) == "EmptyView" else { return false }
        return members.members.allSatisfy { $0.decl.is(InitializerDeclSyntax.self) }
    }

    func checkErasedParameterAttributes(_ parameter: FunctionParameterSyntax, type: TypeRef) {
        guard !parameter.attributes.isEmpty else { return }
        if isViewBuilderAttribute(parameter.attributes), isErasedView(type) { return }
        report(.unsupportedSyntax, at: position(of: parameter), item: "attribute \(text(of: parameter.attributes)) on a parameter", alternative: isViewBuilderAttribute(parameter.attributes) ? erasedViewAlternative : nil)
    }

    func rejectErasedViewTypeArguments(_ syntax: ExprSyntax) throws {
        guard !erasedViewParameterNames.isEmpty, let call = syntax.as(FunctionCallExprSyntax.self),
              let specialization = call.calledExpression.as(GenericSpecializationExprSyntax.self),
              let name = specialization.expression.as(DeclReferenceExprSyntax.self)?.baseName.text,
              let structure = structs[name], isErasedViewStruct(structure) else { return }
        throw failure(.unsupportedType, at: position(of: specialization), item: "\(text(of: specialization)) written with type arguments", alternative: "write \(name)(...) and let the content it is given decide its type")
    }

    func erasedViewArgument(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr? {
        guard let expected, isErasedView(expected) else { return nil }
        let at = position(of: syntax)
        if let closure = syntax.as(ClosureExprSyntax.self) {
            if let signature = closure.signature {
                throw failure(.unsupportedSyntax, at: position(of: signature), item: "generic view content closure with a signature \(text(of: signature))", alternative: erasedContentAlternative)
            }
            return try viewThunk(at: at) { try builtContent(closure.statements, at: at) }
        }
        if isErasedValueSyntax(syntax) { return nil }
        return try viewThunk(at: at) { try viewExpression(syntax).expression }
    }

    func erasedViewCall(_ callee: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard isErasedView(callee.type) else { return nil }
        guard callArguments.items.isEmpty else {
            throw failure(.wrongArguments, at: at, item: "generic view content called with arguments", alternative: erasedContentAlternative)
        }
        return callee
    }

    func erasedViewPlacement(_ syntax: ExprSyntax) throws -> Expr? {
        if let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base, isErasedValueSyntax(base) {
            throw failure(.unsupportedMember, at: position(of: member.declName), item: "\(member.declName.baseName.text) of generic view content", alternative: erasedTypeAlternative)
        }
        guard isErasedValueSyntax(syntax) else { return nil }
        let value = try expression(syntax)
        guard isErasedView(value.type) else { return nil }
        return placedErasedView(value, at: position(of: syntax))
    }

    func isViewThunk(_ function: FunctionDecl) -> Bool {
        viewThunkFunctions.contains(ObjectIdentifier(function))
    }

    private func placedErasedView(_ value: Expr, at: Int32) -> Expr {
        let build = Expr(.field(value, 0), type: .function(parameters: [], result: .view), position: at)
        nextViewSite += 1
        return Expr(.viewScope(site: nextViewSite, Expr(.closureCall(build, []), type: .view, position: at)), type: .view, position: at)
    }

    private func viewThunk(at: Int32, _ build: () throws -> Expr) throws -> Expr {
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
        return Expr(.structInit(erasedViews.thunk, [closure]), type: erasedViewType, position: at)
    }

    private func builtContent(_ statements: CodeBlockItemListSyntax, at: Int32) throws -> Expr {
        let children = try viewBuilderChildren(statements)
        if children.count == 1 { return children[0] }
        return groupedChildren(children, at: at)
    }

    private func isErasedValueSyntax(_ syntax: ExprSyntax) -> Bool {
        if let call = syntax.as(FunctionCallExprSyntax.self) {
            guard call.arguments.isEmpty, call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty else { return false }
            return isErasedValueReference(call.calledExpression)
        }
        return isErasedValueReference(syntax)
    }

    private func isErasedValueReference(_ syntax: ExprSyntax) -> Bool {
        guard erasedViewTypes != nil else { return false }
        if let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            return isErasedValueName(reference.baseName.text)
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
           member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text == "self" {
            return isErasedField(member.declName.baseName.text)
        }
        return false
    }

    private func isErasedValueName(_ name: String) -> Bool {
        switch lookup(name) {
        case .variable(let variable)?: isErasedView(variable.type)
        case .selfMember?: isErasedField(name)
        default: false
        }
    }

    private func isErasedField(_ name: String) -> Bool {
        guard case .variable(let selfVariable)? = lookup("self"), case .structure(let structure) = solver.shallow(selfVariable.type) else { return false }
        return structure.fields.contains { $0.name == name && isErasedView($0.type) }
    }
}
