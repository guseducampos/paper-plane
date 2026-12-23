import EngineDiagnostics
import EngineIR
import SwiftSyntax

struct NominalSyntax {
    let node: DeclSyntax
    let type: TypeRef
    let name: String
}

extension Resolver {
    func nominalIdentity(_ type: TypeRef) -> ObjectIdentifier? {
        switch type {
        case .structure(let structure): ObjectIdentifier(structure)
        case .enumeration(let enumeration): ObjectIdentifier(enumeration)
        default: nil
        }
    }

    func memberBlock(of node: DeclSyntax) -> MemberBlockSyntax? {
        node.as(StructDeclSyntax.self)?.memberBlock ?? node.as(EnumDeclSyntax.self)?.memberBlock ?? node.as(ClassDeclSyntax.self)?.memberBlock
    }

    func nestedTypeDeclarations(in block: MemberBlockSyntax) -> [DeclSyntax] {
        block.members.compactMap { member in
            member.decl.is(StructDeclSyntax.self) || member.decl.is(EnumDeclSyntax.self) ? member.decl : nil
        }
    }

    func nominalName(of declaration: DeclSyntax) -> String? {
        declaration.as(StructDeclSyntax.self)?.name.text ?? declaration.as(EnumDeclSyntax.self)?.name.text ?? declaration.as(ClassDeclSyntax.self)?.name.text
    }

    func currentTypeContext() -> TypeRef? {
        if let declarationContext { return declarationContext }
        if let type = enclosingNominalType() { return type }
        return fieldDefaultOwner.map { .structure($0) }
    }

    func withDeclarationContext<Value>(_ owner: TypeRef?, _ body: () throws -> Value) rethrows -> Value {
        let outer = declarationContext
        declarationContext = owner
        defer { declarationContext = outer }
        return try body()
    }

    func outerTypeChain(from type: TypeRef?) -> [TypeRef] {
        var chain: [TypeRef] = []
        var current = type
        while let owner = current, chain.count <= maximumNestingOfTypes {
            chain.append(owner)
            current = nominalIdentity(owner).flatMap { outerTypes[$0] }
        }
        return chain
    }

    func nestedType(_ name: String, in owner: TypeRef) -> TypeRef? {
        guard let identity = nominalIdentity(solver.shallow(owner)) else { return nil }
        return nestedTypes[identity]?[name]
    }

    func nominalType(named name: String) -> TypeRef? {
        for owner in outerTypeChain(from: currentTypeContext()) {
            if let found = nestedType(name, in: owner) { return found }
        }
        if files.count > 1, let filePrivate = privateTypesByFile[currentFileIndex]?[name] {
            return filePrivate
        }
        if isHiddenTopLevelName(name) { return nil }
        if let structure = structs[name] { return .structure(structure) }
        if let enumeration = enums[name] { return .enumeration(enumeration) }
        return capabilityTypeNamed(name)
    }

    func structNamed(_ name: String) -> StructDecl? {
        if case .structure(let structure)? = nominalType(named: name) { return structure }
        return nil
    }

    func enumNamed(_ name: String) -> EnumDecl? {
        if case .enumeration(let enumeration)? = nominalType(named: name) { return enumeration }
        return nil
    }

    func isProgramTypeName(_ name: String) -> Bool {
        nominalType(named: name) != nil
    }

    func memberScopeParent(of owner: TypeRef?) -> Scope {
        let outers = outerTypeChain(from: owner).dropFirst()
        var parent = currentFileScope
        for outer in outers.reversed() {
            let scope = Scope(parent: parent)
            scope.staticOwner = outer
            parent = scope
        }
        return parent
    }

    func typeReference(_ syntax: ExprSyntax) throws -> TypeRef? {
        if let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            let name = reference.baseName.text
            guard lookup(name) == nil else { return nil }
            try rejectErasedTypeReference(name, at: position(of: reference))
            if name == "Self" { return enclosingNominalType() }
            if let found = nominalType(named: name) { return found }
            if name == "Calendar", let calendar = foundationDateType(named: name) { return calendar }
            if let geometry = geometryType(named: name) { return geometry }
            return nil
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil, let base = member.base,
           let namespace = try capabilityNamespace(base) {
            return capabilities.nested(member.declName.baseName.text, in: namespace.name)
        }
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil, let base = member.base,
              let owner = try typeReference(base) else {
            return nil
        }
        return try qualifiedNestedType(member.declName.baseName.text, in: owner, at: position(of: member.declName))
    }

    func qualifiedNestedType(_ name: String, in owner: TypeRef, at: Int32) throws -> TypeRef? {
        guard let found = nestedType(name, in: owner) else { return nil }
        if let identity = nominalIdentity(found), privateNestedTypes.contains(identity), !isInsideType(owner, declaredIn: typeFile[identity]) {
            throw failure(.unsupportedMember, at: at, item: "private type \(typeName(of: found))")
        }
        if let identity = nominalIdentity(found) {
            try requireModuleAccess(declaredIn: typeFile[identity], isPublic: publicNominals.contains(identity), typeName(of: found), at: at)
        }
        return found
    }

    func resolveMemberType(_ node: MemberTypeSyntax) throws -> TypeRef {
        let at = position(of: node.name)
        let name = node.name.text
        if node.genericArgumentClause != nil {
            throw failure(.unsupportedType, at: at, item: "type \(text(of: node))")
        }
        if let capability = try capabilityMemberType(node) { return capability }
        let qualified = text(of: node)
        if importsSwiftUI, qualified == "DragGesture.Value", isUnshadowedTypeName("DragGesture") {
            return dragGestureValueType
        }
        if importsSwiftUI, qualified == "SpatialTapGesture.Value", isUnshadowedTypeName("SpatialTapGesture") {
            return spatialTapGestureValueType
        }
        if importsSwiftUI, firstClassValueTypes.contains(qualified), isUnshadowedValueType(qualified) {
            return .swiftUIValue(qualified)
        }
        let base = try resolveType(node.baseType)
        if let found = try qualifiedNestedType(name, in: base, at: at) { return found }
        if name == "ID", let identity = try identifiableIDType(of: base, at: at) { return identity }
        switch solver.shallow(base) {
        case .structure, .enumeration:
            throw failure(.unknownName, at: at, item: "\(typeName(of: base)).\(name)")
        default:
            throw failure(.unsupportedType, at: at, item: "type \(text(of: node))")
        }
    }

    private func identifiableIDType(of base: TypeRef, at: Int32) throws -> TypeRef? {
        guard let identity = nominalIdentity(solver.shallow(base)),
              identifiableStructs[identity] != nil || identifiableEnums[identity] != nil else {
            return nil
        }
        guard let declaration = nominalDeclarations[identity] else { return nil }
        if case .structure(let structure) = solver.shallow(base), let field = structure.fields.first(where: { $0.name == "id" && !$0.isStateBox }) {
            return field.type
        }
        guard let block = memberBlock(of: declaration), let annotation = idAnnotation(in: block) else {
            if case .structure(let structure) = solver.shallow(base), !shapedNominals.contains(identity) {
                shapeNominal(declaration, as: .structure(structure))
                if let field = structure.fields.first(where: { $0.name == "id" && !$0.isStateBox }) { return field.type }
            }
            throw failure(.unknownName, at: at, item: "\(typeName(of: base)).ID", alternative: "declare the id property, as in let id = UUID()")
        }
        return try withDeclarationContext(base) { try resolveType(annotation) }
    }

    private func idAnnotation(in block: MemberBlockSyntax) -> TypeSyntax? {
        for member in block.members {
            guard let variable = member.decl.as(VariableDeclSyntax.self), !isStatic(variable.modifiers) else { continue }
            for binding in variable.bindings {
                if binding.pattern.as(IdentifierPatternSyntax.self)?.identifier.text == "id", let type = binding.typeAnnotation?.type {
                    return type
                }
            }
        }
        return nil
    }
}

let maximumNestingOfTypes = 64
