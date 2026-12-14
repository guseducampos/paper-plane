import EngineDiagnostics
import EngineIR
import SwiftSyntax

let observableAlternative = "mark the class @Observable and hold it in @State, pass it to child views, or put it in the environment with .environment(_:)"
private let classInheritanceAlternative = "declare one final class, and share code through its methods or a struct it holds"
private let observableObjectAlternative = "write @Observable final class with plain var properties, @State to own it, and @Bindable or @Environment(Type.self) to read it"

private let classAttributes: Set<String> = ["@Observable", "@MainActor"]

extension Resolver {
    func declareClass(_ node: ClassDeclSyntax, extensions: [InheritedTypeSyntax], declaredTypes: Set<String>) -> StructDecl {
        let name = node.name.text
        let at = position(of: node)
        let structure = StructDecl(name: name)
        let storage = StructDecl(name: name)
        structure.classStorage = storage
        storage.isObjectStorage = true
        structure.environmentKey = allStructs.count + 1
        for modifier in node.modifiers where !["final", "private", "fileprivate", "internal", "public"].contains(modifier.name.text) || modifier.detail != nil {
            report(.unsupportedSyntax, at: position(of: modifier), item: "modifier '\(text(of: modifier))' on a class", alternative: classInheritanceAlternative)
        }
        readClassAttributes(node.attributes, of: structure)
        if node.genericParameterClause != nil || node.genericWhereClause != nil {
            report(.unsupportedSyntax, at: at, item: "generic class", alternative: "declare a class for each element type, or keep the generic part in a struct")
        }
        readClassInheritance(Array(node.inheritanceClause?.inheritedTypes ?? []), extensions: extensions, of: structure, declaredTypes: declaredTypes, at: at)
        return structure
    }

    private func readClassAttributes(_ attributes: AttributeListSyntax, of structure: StructDecl) {
        var seen: Set<String> = []
        for attribute in attributes {
            let written = text(of: attribute).trimmingCharacters(in: .whitespacesAndNewlines)
            guard classAttributes.contains(written), seen.insert(written).inserted else {
                report(
                    .unsupportedSyntax,
                    at: position(of: attribute),
                    item: "attribute \(written) on a class",
                    alternative: written.hasPrefix("@ObservationIgnored") ? observableAlternative : "use @Observable, @MainActor or both"
                )
                continue
            }
            if written == "@Observable", !importsSwiftUI {
                report(.unknownName, at: position(of: attribute), item: "attribute @Observable, which needs import SwiftUI", alternative: "add import SwiftUI at the top of the program")
                continue
            }
            if written == "@Observable" {
                structure.isObservable = true
                structure.tracksWrites = true
                structure.classStorage?.tracksWrites = true
            }
            if written == "@MainActor" { structure.isMainActor = true }
        }
    }

    private func readClassInheritance(_ own: [InheritedTypeSyntax], extensions: [InheritedTypeSyntax], of structure: StructDecl, declaredTypes: Set<String>, at: Int32) {
        var seen: Set<String> = []
        for (index, inherited) in (own + extensions).enumerated() {
            let name = text(of: inherited.type)
            let position = position(of: inherited.type)
            let isExtension = index >= own.count
            guard seen.insert(name).inserted else {
                report(.typeMismatch, at: position, item: isExtension ? "redundant conformance of '\(structure.name)' to protocol '\(name)'" : "duplicate inheritance from '\(name)'")
                continue
            }
            switch name {
            case _ where programProtocols[name] != nil:
                if rejectsConformanceAcrossModules(to: name, at: position) { continue }
                registerProgramConformance(.structure(structure), to: name, at: position)
            case _ where isExtension && declaredTypes.contains(name):
                report(.unsupportedSyntax, at: position, item: "class inheritance from \(name) in an extension", alternative: classInheritanceAlternative)
            case "Identifiable":
                identifiableStructs[ObjectIdentifier(structure)] = isExtension ? position : at
                identifiableAccess[ObjectIdentifier(structure)] = .internal
            case "ObservableObject" where importsSwiftUI:
                report(.unsupportedSyntax, at: position, item: "ObservableObject", alternative: observableObjectAlternative)
            case "Observable":
                report(.unsupportedSyntax, at: position, item: "conformance to Observable without the macro, which Swift does not observe", alternative: "write @Observable before the class instead")
            case "Equatable", "Hashable":
                report(.unsupportedSyntax, at: position, item: "\(name) class", alternative: "compare objects with ===, or compare the fields that identify them")
            case _ where declaredTypes.contains(name):
                report(.unsupportedSyntax, at: position, item: "class inheritance from \(name)", alternative: classInheritanceAlternative)
            default:
                report(.unsupportedSyntax, at: position, item: "class conformance to \(name)", alternative: "a class can conform to Identifiable; mark it @Observable to observe it")
            }
        }
    }

    func shareClassStorage() {
        for structure in allStructs {
            guard let storage = structure.classStorage else { continue }
            storage.fields = structure.fields
            classOwners[ObjectIdentifier(storage)] = structure
            for field in structure.fields where field.isStateBox || field.isBinding || field.isFocusState {
                report(.unsupportedSyntax, at: 0, item: "property wrapper in class \(structure.name)", alternative: observableAlternative)
            }
        }
    }

    func addDefaultClassInitializer(for structure: StructDecl, at: Int32) {
        guard let table = members[ObjectIdentifier(structure)], !table.hasExplicitInitializer else { return }
        if let missing = structure.fields.first(where: { !$0.hasDefault }) {
            report(
                .typeMismatch,
                at: at,
                item: "class '\(structure.name)' has no initializers, because '\(missing.name)' has no initial value",
                alternative: "give every stored property an initial value, or write an init"
            )
        }
        let function = FunctionDecl(name: "init", position: at)
        function.result = .structure(structure)
        table.initializers.append(function)
        table.memberwiseInitializer = function
    }

    func classOwner(of type: TypeRef) -> StructDecl? {
        guard case .structure(let structure) = solver.shallow(type) else { return nil }
        if structure.isClass { return structure }
        return classOwners[ObjectIdentifier(structure)]
    }

    func isClassType(_ type: TypeRef) -> Bool {
        guard case .structure(let structure) = solver.shallow(type) else { return false }
        return structure.isClass
    }

    func objectContents(_ base: Expr) -> Expr {
        guard case .structure(let structure) = solver.shallow(base.type), let storage = structure.classStorage else { return base }
        return Expr(.stateValue(base), type: .structure(storage), position: base.position)
    }

    func newObject(_ structure: StructDecl, contents: Expr, at: Int32) -> Expr {
        library(.makeObject, [contents], .structure(structure), at: at)
    }

    func isMainActorClass(_ owner: TypeRef?) -> Bool {
        guard case .structure(let structure)? = owner else { return false }
        return structure.isMainActor
    }

    func requireMainActorClassAccess(_ structure: StructDecl, _ name: String, at: Int32) {
        guard structure.isMainActor, !isMainActorContext(currentFunction) else { return }
        report(
            .actorIsolation,
            at: at,
            item: "main actor-isolated \(structure.name).\(name) used from code that does not run on the main actor",
            alternative: "use it from a view, a @MainActor function or top-level code"
        )
    }

    func selfMemberInClassInitializer(_ name: String, of storage: StructDecl, at: Int32) -> ResolveAbort? {
        guard let owner = classOwners[ObjectIdentifier(storage)] else { return nil }
        return failure(
            .unsupportedSyntax,
            at: at,
            item: "\(owner.name).\(name) used on self inside its initializer",
            alternative: "set the stored properties in init, and call \(name) on the object after creating it"
        )
    }
}

extension Resolver {
    func identityComparison(negated: Bool, _ left: FoldedExpr, _ right: FoldedExpr, at: Int32) throws -> Expr {
        let name = negated ? "!==" : "==="
        let lhs = try resolveFolded(left, expected: nil)
        guard let object = referencedClass(lhs.type) else {
            if solver.isPoisoned(lhs.type) { throw ResolveAbort() }
            throw identityMismatch(name, lhs.type, at: at)
        }
        let optional = TypeRef.optional(.structure(object))
        let rhs = try resolveFolded(right, expected: optional)
        guard referencedClass(rhs.type) === object || solver.shallow(rhs.type) == optional else {
            if solver.isPoisoned(rhs.type) { throw ResolveAbort() }
            throw identityMismatch(name, rhs.type, at: at)
        }
        let identical = library(.objectsIdentical, [try coerceResolved(lhs, to: optional, at: at), try coerceResolved(rhs, to: optional, at: at)], .bool, at: at)
        return negated ? Expr(.logicalNot(identical), type: .bool, position: at) : identical
    }
}

let classModifierAlternatives: [String: String] = [
    "weak": "hold a strong reference; the engine keeps every object alive until nothing refers to it, and frees cycles when the program stops",
    "unowned": "hold a strong reference; the engine keeps every object alive until nothing refers to it, and frees cycles when the program stops",
    "lazy": "give the property an initial value, or compute it in a computed property",
    "override": "declare one final class without subclasses",
    "required": "declare one final class without subclasses",
    "convenience": "write a designated init that sets every stored property, or a static func that creates the object",
    "class": "write static instead",
    "final": "leave it out; mark the class itself final",
    "dynamic": "leave it out",
]

extension Resolver {
    private func referencedClass(_ type: TypeRef) -> StructDecl? {
        var current = solver.shallow(type)
        if case .optional(let wrapped) = current { current = solver.shallow(wrapped) }
        guard case .structure(let structure) = current, structure.isClass else { return nil }
        return structure
    }

    private func identityMismatch(_ name: String, _ type: TypeRef, at: Int32) -> ResolveAbort {
        failure(
            .typeMismatch,
            at: at,
            item: "'\(name)' cannot compare \(solver.describe(type))",
            alternative: "compare two references to objects of the same class"
        )
    }

    func isBindableAttribute(_ attributes: AttributeListSyntax) -> Bool {
        importsSwiftUI && attributes.count == 1 && text(of: attributes).trimmingCharacters(in: .whitespacesAndNewlines) == "@Bindable"
    }

    func requireBindableType(_ type: TypeRef, of name: String, at: Int32) throws {
        guard case .structure(let structure) = solver.shallow(type), structure.isClass, structure.isObservable else {
            if solver.isPoisoned(type) { throw ResolveAbort() }
            throw failure(
                .typeMismatch,
                at: at,
                item: "@Bindable '\(name)' of type \(solver.describe(type)), which is not an @Observable class",
                alternative: "mark the class @Observable, or use @Binding for a value"
            )
        }
    }

    func bindableProjection(_ name: String, at: Int32) throws -> Expr? {
        switch lookup(name) {
        case .variable(let variable) where bindableLocals.contains(ObjectIdentifier(variable)):
            recordUse(of: variable)
            return bindableRoot(Expr(.variable(variable), type: variable.type, position: at))
        case .selfMember(let selfVariable, let type):
            guard case .structure(let structure) = solver.shallow(type),
                  let index = structure.fields.firstIndex(where: { $0.name == name && $0.isBindable }) else { return nil }
            recordUse(of: selfVariable)
            let base = Expr(.variable(selfVariable), type: type, position: at)
            return bindableRoot(Expr(.field(base, index), type: structure.fields[index].type, position: at))
        default:
            return nil
        }
    }

    private func bindableRoot(_ object: Expr) -> Expr? {
        guard case .structure(let structure) = solver.shallow(object.type), let storage = structure.classStorage else { return nil }
        return Expr(object.kind, type: .stateBox(.structure(storage)), position: object.position)
    }
}

extension Resolver {
    func checkBindableFields() {
        for structure in allStructs {
            for field in structure.fields where field.isBindable {
                let at = nominalDeclarations[ObjectIdentifier(structure)].map { position(of: $0) } ?? 0
                _ = try? requireBindableType(field.type, of: field.name, at: at)
            }
        }
    }
}

private let environmentObjectAlternative = "put an @Observable object in the environment with .environment(object), and read it with @Environment(Type.self)"

extension Resolver {
    func isTypeSelf(_ syntax: ExprSyntax) -> Bool {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "self", let base = member.base else { return false }
        return base.is(DeclReferenceExprSyntax.self)
    }

    func environmentObjectProperty(_ node: VariableDeclSyntax, binding: PatternBindingSyntax, name: String, type typeSyntax: ExprSyntax, in structure: StructDecl) {
        let at = position(of: node)
        guard let typeName = typeSyntax.as(MemberAccessExprSyntax.self)?.base?.as(DeclReferenceExprSyntax.self)?.baseName.text,
              let object = structNamed(typeName), object.isClass, object.isObservable else {
            report(.unsupportedType, at: position(of: typeSyntax), item: "@Environment(\(text(of: typeSyntax))), which is not an @Observable class", alternative: environmentObjectAlternative)
            return
        }
        var isOptional = false
        if let annotation = binding.typeAnnotation {
            let written = text(of: annotation.type).trimmingCharacters(in: .whitespaces)
            if written == "\(typeName)?" {
                isOptional = true
            } else if written != typeName {
                report(.typeMismatch, at: position(of: annotation.type), item: "@Environment(\(typeName).self) read as \(written)", alternative: "write \(typeName), \(typeName)? or leave the type out")
                return
            }
        }
        if structure.fields.contains(where: { $0.name == name || $0.name == "_\(name)" }) {
            report(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
            return
        }
        let objectType = TypeRef.structure(object)
        let fieldType: TypeRef = isOptional ? .optional(objectType) : objectType
        let field = StructField(name: name, isMutable: false, type: fieldType, hasDefault: true)
        field.isPrivate = hasModifier("private", node.modifiers)
        field.accessRank = accessRank(node.modifiers)
        fieldFile[ObjectIdentifier(field)] = currentFileIndex
        let arguments = [
            integer(object.environmentKey, at: at),
            integer(isOptional ? 1 : 0, at: at),
            Expr(.stringLiteral(object.name), type: .string, position: at),
        ]
        field.defaultValue = library(.environmentRead, arguments, fieldType, at: at)
        structure.fields.append(field)
    }

    private func integer(_ value: Int, at: Int32) -> Expr {
        Expr(.integerLiteral(value, Double(value)), type: .int, position: at)
    }

    func environmentObjectArgument(_ call: FunctionCallExprSyntax) -> ExprSyntax? {
        guard call.arguments.count == 1, let argument = call.arguments.first, argument.label == nil, call.trailingClosure == nil,
              !argument.expression.is(KeyPathExprSyntax.self) else { return nil }
        return argument.expression
    }

    func environmentObjectScope(_ receiver: ExprSyntax, object syntax: ExprSyntax, at: Int32) throws -> Expr {
        let object = try expression(syntax)
        guard case .structure(let structure) = solver.shallow(object.type), structure.isClass, structure.isObservable else {
            if solver.isPoisoned(object.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: position(of: syntax), item: ".environment(_:) with \(solver.describe(object.type)), which is not an @Observable class", alternative: environmentObjectAlternative)
        }
        let held = Variable(name: "", isMutable: false, type: object.type, owner: currentFunction)
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        let heldRead = Expr(.variable(held), type: object.type, position: at)
        let view = try viewExpression(receiver).expression
        let body: [Stmt] = [
            .declare(held, object),
            .expression(library(.environmentPush, [integer(structure.environmentKey, at: at), heldRead], .void, at: at)),
            .assign(target: Expr(.variable(result), type: .view, position: at), value: view, position: at),
            .expression(library(.environmentPop, [], .void, at: at)),
        ]
        return Expr(.viewStatements(body, result: result), type: .view, position: at)
    }
}

extension Resolver {
    func rejectUnobservedClassesInViews() {
        for structure in allStructs where viewStructs[ObjectIdentifier(structure)] != nil {
            for field in structure.fields {
                var visited: Set<ObjectIdentifier> = []
                guard let found = unobservedClass(in: field.type, visited: &visited) else { continue }
                let at = nominalDeclarations[ObjectIdentifier(structure)].map { position(of: $0) } ?? 0
                report(
                    .unsupportedType,
                    at: fieldPositions[ObjectIdentifier(field)] ?? at,
                    item: "class \(found.name) without @Observable held by \(structure.name).\(field.name), whose changes SwiftUI does not show",
                    alternative: "mark \(found.name) @Observable"
                )
            }
        }
    }

    func unobservedClass(in type: TypeRef, visited: inout Set<ObjectIdentifier>) -> StructDecl? {
        switch solver.shallow(type) {
        case .array(let element), .optional(let element), .stateBox(let element), .sequence(_, let element):
            return unobservedClass(in: element, visited: &visited)
        case .structure(let structure):
            guard visited.insert(ObjectIdentifier(structure)).inserted else { return nil }
            if structure.isClass, !structure.isObservable, structure.fields.contains(where: \.isMutable) {
                return structure
            }
            for field in structure.fields {
                if let found = unobservedClass(in: field.type, visited: &visited) { return found }
            }
            return nil
        case .enumeration(let enumeration):
            guard visited.insert(ObjectIdentifier(enumeration)).inserted else { return nil }
            for enumCase in enumeration.cases {
                for payload in enumCase.payload {
                    if let found = unobservedClass(in: payload.type, visited: &visited) { return found }
                }
            }
            return nil
        default:
            return nil
        }
    }

    func rejectUnobservedGlobalReadInAView(_ variable: Variable) {
        guard variable.isFileScope else { return }
        rejectUnobservedRead(of: "global '\(variable.name)'", type: variable.type)
    }

    func rejectUnobservedRead(of item: String, type: TypeRef) {
        var visited: Set<ObjectIdentifier> = []
        guard let found = unobservedClass(in: type, visited: &visited) else { return }
        let reader = defaultValueFunction ?? currentFunction
        let position = defaultValueFunction != nil ? defaultValuePosition ?? reader.position : reader.position
        if defaultValueFunction == nil, fieldDefaultOwner != nil {
            unobservedDefaultReads.append((item, found, defaultValuePosition ?? currentFunction.position))
            return
        }
        guard isInsideAView(reader) else {
            let key = ObjectIdentifier(reader)
            if unobservedGlobalReads[key] == nil {
                unobservedGlobalReads[key] = UnobservedRead(item: item, found: found, function: reader, position: position)
            }
            return
        }
        report(
            .unsupportedType,
            at: position,
            item: "\(item) holds class \(found.name) without @Observable, whose changes SwiftUI does not show",
            alternative: "mark \(found.name) @Observable and hold it in @State"
        )
    }

    func rejectUnobservedGlobalsReachableFromViews(rootViewExists: Bool) {
        var reads: [(item: String, found: StructDecl, position: Int32)] = rootViewExists ? unobservedDefaultReads : []
        if !unobservedGlobalReads.isEmpty {
            var reachable: Set<ObjectIdentifier> = []
            var pending = allFunctions.filter { isInsideAView($0) }
            if rootViewExists {
                for function in allFunctions {
                    pending += function.body.flatMap(\.expressions).flatMap(functionValues)
                }
                pending += defaultValueRoots.flatMap(functionValues)
                pending += fieldDefaultRoots.flatMap(calledFunctions)
            }
            while let function = pending.popLast() {
                guard reachable.insert(ObjectIdentifier(function)).inserted else { continue }
                pending += function.body.flatMap(\.expressions).flatMap(calledFunctions)
                pending += function.parameters.compactMap(\.defaultValue).flatMap(calledFunctions)
            }
            reads += unobservedGlobalReads.values
                .filter { reachable.contains(ObjectIdentifier($0.function)) && !isInsideAView($0.function) }
                .map { ($0.item, $0.found, $0.position) }
        }
        var reported: Set<Int32> = []
        for read in reads.sorted(by: { $0.position < $1.position }) where reported.insert(read.position).inserted {
            report(
                .unsupportedType,
                at: read.position,
                item: "\(read.item) holds class \(read.found.name) without @Observable, read by code a view runs, whose changes SwiftUI does not show",
                alternative: "mark \(read.found.name) @Observable and hold it in @State"
            )
        }
    }

    private func functionValues(_ expression: Expr) -> [FunctionDecl] {
        var found: [FunctionDecl] = []
        switch expression.kind {
        case .closure(let function), .functionReference(let function):
            found.append(function)
            found += function.body.flatMap(\.expressions).flatMap(functionValues)
        default:
            break
        }
        return found + expression.children.flatMap(functionValues)
    }

    private func calledFunctions(_ expression: Expr) -> [FunctionDecl] {
        var found = observerFunctions(reachedBy: expression)
        switch expression.kind {
        case .call(let function, _), .mutatingCall(let function, _, _), .localCall(_, let function, _),
             .closure(let function), .functionReference(let function):
            found.append(function)
        default:
            break
        }
        return found + expression.children.flatMap(calledFunctions)
    }

    private func isInsideAView(_ start: FunctionDecl) -> Bool {
        var function: FunctionDecl? = start
        while let current = function {
            if let selfVariable = current.selfVariable, case .structure(let structure) = solver.shallow(selfVariable.type),
               viewStructs[ObjectIdentifier(structure)] != nil {
                return true
            }
            function = current.parent
        }
        return false
    }

}
