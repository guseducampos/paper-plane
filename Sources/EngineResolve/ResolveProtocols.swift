import EngineDiagnostics
import EngineIR
import SwiftSyntax

let maximumProgramProtocolConformers = 256
let maximumProgramProtocols = 256
let maximumProtocolExtensionMembers = 1_024
let maximumProtocolRequirements = 256
let maximumProtocolWitnessChecks = 262_144
let maximumProtocolDispatchCases = 65_536
let swiftUIProtocolNames: Set<String> = ["View", "Shape", "ShapeStyle", "ViewModifier", "ButtonStyle", "LabelStyle", "App", "Scene", "InsettableShape"]

struct PropertyRequirement {
    let name: String
    let type: TypeRef
    let isSettable: Bool
    let position: Int32
    let getter: FunctionDecl
}

struct MethodRequirement {
    let name: String
    let labels: [String?]
    let parameterTypes: [TypeRef]
    let result: TypeRef
    let isMutating: Bool
    let position: Int32
    let dispatch: FunctionDecl
}

enum PropertyWitness {
    case field(Int)
    case getter(FunctionDecl)
    case extensionDefault(FunctionDecl)

    var isOwnWitness: Bool {
        if case .extensionDefault = self { return false }
        return true
    }
}

enum MethodWitness {
    case method(FunctionDecl)
    case extensionDefault(FunctionDecl)

    var isOwnWitness: Bool {
        if case .method = self { return true }
        return false
    }
}

extension Optional where Wrapped == PropertyWitness {
    var isOwnWitness: Bool { self?.isOwnWitness == true }
}

extension Optional where Wrapped == MethodWitness {
    var isOwnWitness: Bool { self?.isOwnWitness == true }
}

final class ProgramProtocol {
    let name: String
    let node: ProtocolDeclSyntax
    let fileIndex: Int
    let existential: EnumDecl
    var properties: [PropertyRequirement] = []
    var methods: [MethodRequirement] = []
    var extensionMembers = NominalMembers()
    var extensionOnlyNames: Set<String> = []
    var conformers: [TypeRef] = []
    var conformancePositions: [ObjectIdentifier: Int32] = [:]
    var archetypeCases: Set<Int> = []
    var caseIndexes: [TypeRef: Int] = [:]
    var isSendable = false

    init(name: String, node: ProtocolDeclSyntax, fileIndex: Int) {
        self.name = name
        self.node = node
        self.fileIndex = fileIndex
        existential = EnumDecl(name: "any \(name)")
        existential.isProtocolExistential = true
    }

    var type: TypeRef { .enumeration(existential) }

    var sortedExtensionOnlyNames: [String] = []

    var requirementNamesInOrder: [String] {
        properties.map(\.name) + methods.map(\.name)
    }

    func requirementNames() -> Set<String> {
        Set(properties.map(\.name)).union(methods.map(\.name))
    }
}

extension Resolver {
    func collectProgramProtocols(_ declarations: [DeclSyntax], declaredTypes: Set<String>) {
        for declaration in declarations {
            guard let node = declaration.as(ProtocolDeclSyntax.self) else { continue }
            let name = node.name.text
            let at = position(of: node)
            guard programProtocols.count < maximumProgramProtocols else {
                report(.unsupportedSyntax, at: at, item: "more than \(maximumProgramProtocols) protocols in the program", alternative: "declare fewer protocols")
                return
            }
            if programProtocols[name] != nil || declaredTypes.contains(name) {
                report(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
                continue
            }
            if isReservedProtocolName(name) {
                report(
                    .unsupportedSyntax,
                    at: at,
                    item: "protocol \(name), named like a protocol or type of the standard library or SwiftUI",
                    alternative: "give the protocol a name of its own"
                )
                continue
            }
            let program = ProgramProtocol(name: name, node: node, fileIndex: currentFileIndex)
            members[ObjectIdentifier(program.existential)] = NominalMembers()
            programProtocols[name] = program
            programProtocolsByExistential[ObjectIdentifier(program.existential)] = program
        }
    }

    private func isReservedProtocolName(_ name: String) -> Bool {
        isKnownLibraryTypeName(name) || (importsSwiftUI && ["Content", "Configuration"].contains(name))
    }

    func programProtocol(of type: TypeRef) -> ProgramProtocol? {
        guard !programProtocolsByExistential.isEmpty, case .enumeration(let declaration) = solver.shallow(type) else { return nil }
        return programProtocolsByExistential[ObjectIdentifier(declaration)]
    }

    func registerProgramConformance(_ type: TypeRef, to name: String, at: Int32) {
        guard let program = programProtocols[name], let identity = nominalIdentity(type) else { return }
        if case .structure(let structure) = type, structure.isMainActor {
            report(.unsupportedSyntax, at: at, item: "main-actor class \(structure.name) conforming to the nonisolated protocol \(name)", alternative: "leave out @MainActor, as an @Observable class needs no actor to drive views, or conform a struct the class holds")
            return
        }
        if viewStructs[identity] != nil || viewModifierStructs[identity] != nil || customStyleStructs[identity] != nil || shapeStructs[identity] != nil {
            report(.unsupportedSyntax, at: at, item: "conformance of a view, modifier, style or shape to the protocol \(name)", alternative: "conform a plain struct, enum or final class that the view holds")
            return
        }
        guard program.conformers.count < maximumProgramProtocolConformers else {
            report(.unsupportedSyntax, at: at, item: "more than \(maximumProgramProtocolConformers) types conforming to \(name)")
            return
        }
        program.conformancePositions[identity] = at
        program.conformers.append(type)
        program.caseIndexes[type] = program.existential.cases.count
        program.existential.cases.append(EnumCaseDecl(name: "$\(typeName(of: type))", index: program.existential.cases.count, payload: [EnumPayloadField(label: nil, type: type)]))
        protocolConformances[identity, default: []].append(name)
    }

    func registerArchetypeConformance(_ archetype: TypeRef, to name: String) {
        guard let program = programProtocols[name], let identity = nominalIdentity(archetype) else { return }
        if let shared = program.archetypeCases.first {
            program.caseIndexes[archetype] = shared
        } else {
            let index = program.existential.cases.count
            program.archetypeCases.insert(index)
            program.caseIndexes[archetype] = index
            program.existential.cases.append(EnumCaseDecl(name: "$archetype", index: index, payload: [EnumPayloadField(label: nil, type: archetype)]))
        }
        protocolConformances[identity, default: []].append(name)
    }

    func conforms(_ type: TypeRef, to name: String) -> Bool {
        guard let identity = nominalIdentity(solver.shallow(type)) else { return false }
        return protocolConformances[identity]?.contains(name) == true
    }

    func existentialCaseIndex(of type: TypeRef, in program: ProgramProtocol) -> Int? {
        program.caseIndexes[solver.shallow(type)]
    }

    func wrapInExistential(_ value: Expr, _ program: ProgramProtocol) -> Expr? {
        guard let index = existentialCaseIndex(of: value.type, in: program) else { return nil }
        return Expr(.enumCase(program.existential, index, [value]), type: program.type, position: value.position)
    }

    func protocolTypeReference(_ name: String, specifier: Keyword?, at: Int32) throws -> TypeRef? {
        guard let program = visibleProgramProtocol(name) else {
            if programProtocols[name] != nil {
                try requireVisibleTopLevelName(name, at: at)
                throw failure(.unknownName, at: at, item: "\(name), a private protocol of another file")
            }
            return nil
        }
        if specifier == .some {
            throw failure(.unsupportedSyntax, at: at, item: "some \(name)", alternative: "write any \(name), or a generic parameter <T: \(name)>")
        }
        return program.type
    }
}

extension Resolver {
    func declareProgramProtocols(_ fileDeclarations: [[DeclSyntax]]) {
        guard !programProtocols.isEmpty else { return }
        var extensionsByName: [String: [(fileIndex: Int, node: ExtensionDeclSyntax)]] = [:]
        for (fileIndex, declarations) in fileDeclarations.enumerated() {
            for declaration in declarations {
                guard let node = declaration.as(ExtensionDeclSyntax.self), let extended = node.extendedType.as(IdentifierTypeSyntax.self),
                      extended.genericArgumentClause == nil, programProtocols[extended.name.text] != nil else { continue }
                extensionsByName[extended.name.text, default: []].append((fileIndex: fileIndex, node: node))
            }
        }
        let sorted = programProtocols.values.sorted {
            if $0.fileIndex != $1.fileIndex { return $0.fileIndex < $1.fileIndex }
            return $0.node.positionAfterSkippingLeadingTrivia.utf8Offset < $1.node.positionAfterSkippingLeadingTrivia.utf8Offset
        }
        for program in sorted {
            withDeclarationContext(program.type) {
                withFileContext(program.fileIndex) {
                    rejectUnsupportedProtocolFeatures(program)
                }
                declareProtocolExtensions(of: program, in: extensionsByName[program.name] ?? [])
                withFileContext(program.fileIndex) {
                    declareRequirements(of: program)
                    exposeExtensionMembers(of: program)
                }
            }
        }
    }

    private func rejectUnsupportedProtocolFeatures(_ program: ProgramProtocol) {
        let node = program.node
        let at = position(of: node)
        if let inheritance = node.inheritanceClause {
            let names = inheritance.inheritedTypes.map { text(of: $0.type) }
            if names == ["Sendable"] {
                program.isSendable = true
            } else {
                report(.unsupportedSyntax, at: at, item: "protocol \(program.name) inheriting \(text(of: inheritance.inheritedTypes))", alternative: "declare the requirements in one protocol, and list each protocol on the conforming type; Sendable alone may be inherited")
            }
        }
        if node.primaryAssociatedTypeClause != nil {
            report(.unsupportedSyntax, at: at, item: "primary associated type of \(program.name)", alternative: "declare the requirements with concrete types")
        }
        if let whereClause = node.genericWhereClause {
            report(.unsupportedSyntax, at: at, item: "where clause \(text(of: whereClause)) on a protocol")
        }
        if !node.attributes.isEmpty {
            report(.unsupportedSyntax, at: at, item: "attribute \(text(of: node.attributes)) on a protocol")
        }
        rejectUnsupportedModifiers(node.modifiers, allowing: [])
    }

    private func declareProtocolExtensions(of program: ProgramProtocol, in extensions: [(fileIndex: Int, node: ExtensionDeclSyntax)]) {
        let table = membersTable(of: program.type)
        var memberCount = 0
        for entry in extensions {
            withFileContext(entry.fileIndex) {
                let node = entry.node
                let at = position(of: node)
                if let inheritance = node.inheritanceClause {
                    report(.unsupportedSyntax, at: at, item: "conformance \(text(of: inheritance)) added to the protocol \(program.name)", alternative: "list the protocol on each conforming type")
                }
                if let whereClause = node.genericWhereClause {
                    report(.unsupportedSyntax, at: at, item: "where clause \(text(of: whereClause)) on an extension of \(program.name)", alternative: "write the member in an extension of each type that needs it")
                }
                if let modifier = node.modifiers.first {
                    report(.unsupportedSyntax, at: position(of: modifier), item: "modifier '\(text(of: modifier))' on an extension", alternative: "put the access level on each member")
                }
                if !node.attributes.isEmpty {
                    report(.unsupportedSyntax, at: at, item: "attribute \(text(of: node.attributes))")
                }
                for member in node.memberBlock.members {
                    memberCount += 1
                    guard memberCount <= maximumProtocolExtensionMembers else {
                        report(.unsupportedSyntax, at: position(of: member), item: "more than \(maximumProtocolExtensionMembers) members in the extensions of \(program.name)", alternative: "split the members across several protocols")
                        break
                    }
                    declareProtocolExtensionMember(member.decl, of: program)
                }
            }
        }
        if let table {
            program.extensionMembers = NominalMembers()
            program.extensionMembers.methods = table.methods
            program.extensionMembers.computed = table.computed
            members[ObjectIdentifier(program.existential)] = NominalMembers()
        }
    }

    private func declareProtocolExtensionMember(_ declaration: DeclSyntax, of program: ProgramProtocol) {
        let at = position(of: declaration)
        let modifiers = declaration.asProtocol(WithModifiersSyntax.self)?.modifiers
        if let modifiers, isStatic(modifiers) {
            report(.unsupportedSyntax, at: at, item: "static member in an extension of the protocol \(program.name)", alternative: "write the static member in each conforming type")
            return
        }
        if let modifiers, isMutating(modifiers) {
            report(.unsupportedSyntax, at: at, item: "mutating method in an extension of the protocol \(program.name)", alternative: "write it in each conforming type, or return a new value")
            return
        }
        if let modifiers, modifiers.contains(where: { ["private", "fileprivate"].contains($0.name.text) }) {
            report(.unsupportedSyntax, at: at, item: "private member in an extension of the protocol \(program.name)", alternative: "leave out private and fileprivate, or write the helper in each conforming type")
            return
        }
        switch declaration.as(DeclSyntaxEnum.self) {
        case .functionDecl(let node):
            if node.signature.effectSpecifiers != nil || node.signature.parameterClause.parameters.contains(where: { inoutParameterBase($0.type) != nil }) {
                report(.unsupportedSyntax, at: at, item: "throwing, async or inout method in an extension of the protocol \(program.name)", alternative: "write the method in each conforming type")
                return
            }
            if node.genericParameterClause != nil {
                report(.unsupportedSyntax, at: at, item: "generic method in an extension of the protocol \(program.name)", alternative: "write a generic top-level function constrained to \(program.name)")
                return
            }
            if node.signature.returnClause.map({ text(of: $0.type).hasPrefix("some ") }) == true {
                report(.unsupportedSyntax, at: at, item: "opaque result in an extension of the protocol \(program.name)", alternative: "return a concrete type")
                return
            }
            declareFunction(node, owner: program.type)
        case .variableDecl(let node):
            if node.bindings.contains(where: { $0.accessorBlock == nil }) {
                report(.typeMismatch, at: at, item: "extensions must not contain stored properties")
                return
            }
            if node.bindings.contains(where: { $0.typeAnnotation.map { text(of: $0.type).hasPrefix("some ") } == true }) {
                report(.unsupportedSyntax, at: at, item: "opaque type in an extension of the protocol \(program.name)", alternative: "use a concrete type")
                return
            }
            if !node.attributes.isEmpty {
                report(.unsupportedSyntax, at: at, item: "attribute \(text(of: node.attributes))")
            }
            if node.bindings.contains(where: { binding in
                guard case .accessors(let list)? = binding.accessorBlock?.accessors else { return false }
                return list.contains { $0.accessorSpecifier.tokenKind != .keyword(.get) }
            }) {
                report(.unsupportedSyntax, at: at, item: "setter in an extension of the protocol \(program.name)", alternative: "declare a get-only property")
                return
            }
            declareProperties(node, owner: program.type)
        default:
            report(.unsupportedSyntax, at: at, item: "this declaration in an extension of the protocol \(program.name)", alternative: "declare computed properties and methods")
        }
    }

    private func declareRequirements(of program: ProgramProtocol) {
        for member in program.node.memberBlock.members {
            let declaration = member.decl
            let at = position(of: declaration)
            guard program.properties.count + program.methods.count < maximumProtocolRequirements else {
                report(.unsupportedSyntax, at: at, item: "more than \(maximumProtocolRequirements) requirements in the protocol \(program.name)", alternative: "split the requirements into several protocols")
                return
            }
            switch declaration.as(DeclSyntaxEnum.self) {
            case .variableDecl(let node):
                declarePropertyRequirement(node, of: program, at: at)
            case .functionDecl(let node):
                declareMethodRequirement(node, of: program, at: at)
            case .associatedTypeDecl:
                report(.unsupportedSyntax, at: at, item: "associated type in the protocol \(program.name)", alternative: "declare the requirements with concrete types")
            case .initializerDecl:
                report(.unsupportedSyntax, at: at, item: "initializer requirement in the protocol \(program.name)", alternative: "create values through each conforming type, or a static func of that type")
            case .subscriptDecl:
                report(.unsupportedSyntax, at: at, item: "subscript requirement in the protocol \(program.name)", alternative: "declare a method requirement")
            default:
                report(.unsupportedSyntax, at: at, item: "this requirement in the protocol \(program.name)", alternative: "declare var name: Type { get } and func requirements")
            }
        }
    }

    private func mentionsSelfOrOpaqueType(_ syntax: some SyntaxProtocol) -> Bool {
        syntax.tokens(viewMode: .sourceAccurate).contains { $0.tokenKind == .keyword(.Self) || $0.tokenKind == .keyword(.some) }
    }

    private func declarePropertyRequirement(_ node: VariableDeclSyntax, of program: ProgramProtocol, at: Int32) {
        guard node.bindingSpecifier.tokenKind == .keyword(.var), node.bindings.count == 1, let binding = node.bindings.first,
              let identifier = binding.pattern.as(IdentifierPatternSyntax.self), let annotation = binding.typeAnnotation?.type,
              case .accessors(let accessors)? = binding.accessorBlock?.accessors, node.attributes.isEmpty else {
            report(.unsupportedSyntax, at: at, item: "property requirement \(text(of: node))", alternative: "write var name: Type { get } or { get set }")
            return
        }
        if isStatic(node.modifiers) {
            report(.unsupportedSyntax, at: at, item: "static requirement in the protocol \(program.name)", alternative: "declare the static member in each conforming type")
            return
        }
        rejectUnsupportedModifiers(node.modifiers, allowing: [])
        let specifiers = accessors.map(\.accessorSpecifier.tokenKind)
        let isSettable = specifiers == [.keyword(.get), .keyword(.set)]
        guard specifiers == [.keyword(.get)] || isSettable, accessors.allSatisfy({ $0.body == nil && $0.effectSpecifiers == nil && $0.modifier == nil }) else {
            report(.unsupportedSyntax, at: at, item: "property requirement \(identifier.identifier.text) with accessors other than { get } or { get set }", alternative: "write { get } or { get set }")
            return
        }
        if mentionsSelfOrOpaqueType(annotation) {
            report(.unsupportedSyntax, at: at, item: "Self or an opaque type in the requirement \(identifier.identifier.text)", alternative: "use a concrete type")
            return
        }
        let name = identifier.identifier.text
        guard !program.requirementNames().contains(name) else {
            report(.ambiguous, at: at, item: "invalid redeclaration of '\(name)'")
            return
        }
        let type: TypeRef
        do {
            type = try resolveType(annotation)
        } catch {
            return
        }
        if type == .view {
            report(.unsupportedSyntax, at: at, item: "view requirement \(name) in the protocol \(program.name)", alternative: "keep the data in the protocol and build the view in a View struct")
            return
        }
        let getter = FunctionDecl(name: name, position: at)
        getter.result = type
        getter.selfVariable = Variable(name: "self", isMutable: false, type: program.type, owner: getter)
        allFunctions.append(getter)
        membersTable(of: program.type)?.computed[name] = getter
        program.properties.append(PropertyRequirement(name: name, type: type, isSettable: isSettable, position: at, getter: getter))
    }

    private func declareMethodRequirement(_ node: FunctionDeclSyntax, of program: ProgramProtocol, at: Int32) {
        if isStatic(node.modifiers) {
            report(.unsupportedSyntax, at: at, item: "static requirement in the protocol \(program.name)", alternative: "declare the static member in each conforming type")
            return
        }
        if case .binaryOperator = node.name.tokenKind {
            report(.unsupportedSyntax, at: at, item: "operator requirement in the protocol \(program.name)", alternative: "declare a method requirement with a name")
            return
        }
        if node.body != nil {
            report(.typeMismatch, at: at, item: "protocol methods must not have bodies", alternative: "write the default in an extension of \(program.name)")
            return
        }
        if node.genericParameterClause != nil || node.genericWhereClause != nil || !node.attributes.isEmpty || node.signature.effectSpecifiers != nil {
            report(.unsupportedSyntax, at: at, item: "requirement \(node.name.text) with generics, attributes or effects", alternative: "declare a plain method requirement")
            return
        }
        if mentionsSelfOrOpaqueType(node.signature) {
            report(.unsupportedSyntax, at: at, item: "Self or an opaque type in the requirement \(node.name.text)", alternative: "use concrete types")
            return
        }
        rejectUnsupportedModifiers(node.modifiers, allowing: ["mutating"])
        let dispatch = FunctionDecl(name: node.name.text, position: at)
        var labels: [String?] = []
        var types: [TypeRef] = []
        do {
            for parameter in node.signature.parameterClause.parameters {
                if parameter.defaultValue != nil || parameter.ellipsis != nil || inoutParameterBase(parameter.type) != nil {
                    report(.unsupportedSyntax, at: position(of: parameter), item: "parameter \(text(of: parameter)) of a requirement", alternative: "take a plain value")
                    return
                }
                let type = try resolveType(parameter.type)
                let label: String? = parameter.firstName.tokenKind == .wildcard ? nil : parameter.firstName.text
                let variable = Variable(name: parameter.secondName?.text ?? parameter.firstName.text, isMutable: false, type: type, owner: dispatch)
                dispatch.parameters.append(Parameter(label: label, variable: variable, defaultValue: nil))
                labels.append(label)
                types.append(type)
            }
            dispatch.result = try node.signature.returnClause.map { try resolveType($0.type) } ?? .void
        } catch {
            return
        }
        if dispatch.result == .view || types.contains(.view) {
            report(.unsupportedSyntax, at: at, item: "view requirement \(node.name.text) in the protocol \(program.name)", alternative: "keep the data in the protocol and build the view in a View struct")
            return
        }
        let isMutatingRequirement = isMutating(node.modifiers)
        if program.properties.contains(where: { $0.name == dispatch.name }) || program.methods.contains(where: { $0.name == dispatch.name && $0.labels == labels }) {
            report(.ambiguous, at: at, item: "invalid redeclaration of '\(dispatch.name)'")
            return
        }
        if program.methods.contains(where: { $0.name == dispatch.name }) {
            report(.unsupportedSyntax, at: at, item: "overloaded requirement \(dispatch.name)", alternative: "give each requirement its own name")
            return
        }
        dispatch.selfVariable = Variable(name: "self", isMutable: isMutatingRequirement, type: program.type, owner: dispatch)
        dispatch.isMutating = isMutatingRequirement
        allFunctions.append(dispatch)
        membersTable(of: program.type)?.methods[dispatch.name, default: []].append(dispatch)
        program.methods.append(MethodRequirement(name: dispatch.name, labels: labels, parameterTypes: types, result: dispatch.result, isMutating: isMutatingRequirement, position: at, dispatch: dispatch))
    }

    private func exposeExtensionMembers(of program: ProgramProtocol) {
        guard let table = membersTable(of: program.type) else { return }
        let requirements = program.requirementNames()
        for (name, getter) in program.extensionMembers.computed {
            if let requirement = program.properties.first(where: { $0.name == name }) {
                if !sameType(getter.result, requirement.type) {
                    report(.unsupportedSyntax, at: getter.position, item: "\(name) in an extension of \(program.name) with a type other than its requirement's", alternative: "give it the requirement's type, or another name")
                }
                continue
            }
            if requirements.contains(name) {
                report(.unsupportedSyntax, at: getter.position, item: "\(name) in an extension of \(program.name), named like a method requirement", alternative: "give it another name")
                continue
            }
            program.extensionOnlyNames.insert(name)
            table.computed[name] = getter
        }
        for (name, functions) in program.extensionMembers.methods {
            if let requirement = program.methods.first(where: { $0.name == name }) {
                for function in functions where !matches(function, requirement) {
                    report(.unsupportedSyntax, at: function.position, item: "\(name) in an extension of \(program.name) beside the requirement of that name with another signature", alternative: "give the extension method another name")
                }
                continue
            }
            if requirements.contains(name) {
                report(.unsupportedSyntax, at: functions[0].position, item: "\(name) in an extension of \(program.name), named like a property requirement", alternative: "give it another name")
                continue
            }
            if functions.count > 1 {
                report(.unsupportedSyntax, at: functions[1].position, item: "overloaded method \(name) in an extension of \(program.name)", alternative: "give each method its own name")
            }
            program.extensionOnlyNames.insert(name)
            table.methods[name] = functions
        }
        program.sortedExtensionOnlyNames = program.extensionOnlyNames.sorted()
    }

    func sameType(_ first: TypeRef, _ second: TypeRef) -> Bool {
        specializationKey(first) == specializationKey(second)
    }

    private func matches(_ function: FunctionDecl, _ requirement: MethodRequirement) -> Bool {
        function.parameters.map(\.label) == requirement.labels
            && function.parameters.count == requirement.parameterTypes.count
            && zip(function.parameters, requirement.parameterTypes).allSatisfy { sameType($0.variable.type, $1) }
            && sameType(function.result, requirement.result)
    }
}

extension Resolver {
    func finishProgramProtocols() {
        guard !programProtocols.isEmpty else { return }
        var witnessChecks = 0
        var dispatchCases = 0
        for program in programProtocols.values.sorted(by: { position(of: $0.node) < position(of: $1.node) }) {
            let requirementCount = program.properties.count + program.methods.count
            var propertyWitnesses: [Int: [PropertyWitness?]] = [:]
            var methodWitnesses: [Int: [MethodWitness?]] = [:]
            for (index, enumCase) in program.existential.cases.enumerated() where !program.archetypeCases.contains(index) {
                guard let type = enumCase.payload.first?.type, let identity = nominalIdentity(type) else { continue }
                let at = program.conformancePositions[identity] ?? position(of: program.node)
                witnessChecks += requirementCount + program.extensionOnlyNames.count + 1
                guard witnessChecks <= maximumProtocolWitnessChecks else {
                    report(.unsupportedSyntax, at: at, item: "more than \(maximumProtocolWitnessChecks) requirements checked across the program's conformances", alternative: "use fewer requirements or fewer conforming types")
                    return
                }
                rejectNonSendableConformer(type, of: program, at: at)
                let fields = fieldIndexes(of: type)
                let properties = program.properties.map { propertyWitness(for: $0, of: type, fields: fields, in: program, at: at) }
                let methods = program.methods.map { methodWitness(for: $0, of: type, in: program, at: at) }
                propertyWitnesses[index] = properties
                methodWitnesses[index] = methods
                rejectNearMissMembers(of: type, fields: fields, in: program, defaulted: zip(program.properties, properties).filter { !$1.isOwnWitness && $1 != nil }.map(\.0.name)
                    + zip(program.methods, methods).filter { !$1.isOwnWitness && $1 != nil }.map(\.0.name), at: at)
            }
            dispatchCases += propertyWitnesses.values.reduce(0) { $0 + $1.filter(\.isOwnWitness).count }
            dispatchCases += methodWitnesses.values.reduce(0) { $0 + $1.filter(\.isOwnWitness).count }
            guard dispatchCases <= maximumProtocolDispatchCases else {
                report(.unsupportedSyntax, at: position(of: program.node), item: "more than \(maximumProtocolDispatchCases) witnesses of protocol requirements in the program", alternative: "use fewer requirements or fewer conforming types")
                return
            }
            for (offset, requirement) in program.properties.enumerated() {
                let fallback = program.extensionMembers.computed[requirement.name]
                requirement.getter.body = getterDispatchBody(program, requirement, fallback: fallback) { index in
                    propertyWitnesses[index].flatMap { $0.indices.contains(offset) ? $0[offset] : nil }
                }
            }
            for (offset, requirement) in program.methods.enumerated() {
                requirement.dispatch.body = methodDispatchBody(program, requirement) { index in
                    methodWitnesses[index].flatMap { $0.indices.contains(offset) ? $0[offset] : nil }
                }
            }
        }
    }

    private func fieldIndexes(of type: TypeRef) -> [String: Int] {
        guard case .structure(let structure) = solver.shallow(type) else { return [:] }
        var indexes: [String: Int] = [:]
        for (index, field) in structure.fields.enumerated() where indexes[field.name] == nil {
            indexes[field.name] = index
        }
        return indexes
    }

    private func ownMemberCount(named name: String, of type: TypeRef, fields: [String: Int]) -> Int {
        let field = fields[name] == nil ? 0 : 1
        guard let table = membersTable(of: type) else { return field }
        return field + (table.methods[name]?.count ?? 0) + (table.computed[name] == nil ? 0 : 1) + (table.genericMethods[name] == nil ? 0 : 1)
            + (table.staticMethods[name]?.count ?? 0) + (table.staticProperties[name] == nil ? 0 : 1)
    }

    private func rejectNearMissMembers(of type: TypeRef, fields: [String: Int], in program: ProgramProtocol, defaulted: [String], at: Int32) {
        for name in defaulted + program.sortedExtensionOnlyNames where ownMemberCount(named: name, of: type, fields: fields) > 0 {
            report(
                .unsupportedSyntax,
                at: at,
                item: "\(typeName(of: type)).\(name) beside the extension of \(program.name) that provides \(name)",
                alternative: "rename \(typeName(of: type)).\(name), or give it exactly the requirement's signature so it is the witness"
            )
        }
        let defaultedNames = Set(defaulted)
        for name in program.requirementNamesInOrder where !defaultedNames.contains(name) && ownMemberCount(named: name, of: type, fields: fields) > 1 {
            report(
                .unsupportedSyntax,
                at: at,
                item: "\(typeName(of: type)) has more than one member named \(name), the name of a requirement of \(program.name)",
                alternative: "keep only the witness named \(name), and give the other members their own names"
            )
        }
    }

    private func rejectNonSendableConformer(_ type: TypeRef, of program: ProgramProtocol, at: Int32) {
        guard program.isSendable, !isSendableArgument(type) else { return }
        report(
            .typeMismatch,
            at: at,
            item: "type '\(typeName(of: type))' does not conform to Sendable, which the protocol \(program.name) requires",
            alternative: "use a struct or enum whose stored values are Sendable"
        )
    }

    private func propertyWitness(for requirement: PropertyRequirement, of type: TypeRef, fields: [String: Int], in program: ProgramProtocol, at: Int32) -> PropertyWitness? {
        let table = membersTable(of: type)
        if case .structure(let structure) = solver.shallow(type), let index = fields[requirement.name] {
            let field = structure.fields[index]
            guard !field.isStateBox, sameType(field.type, requirement.type) else {
                reportMissingWitness(type, program, requirement: "var \(requirement.name): \(solver.describe(requirement.type))", at: at)
                return nil
            }
            if requirement.isSettable, !field.isMutable {
                reportMissingWitness(type, program, requirement: "var \(requirement.name): \(solver.describe(requirement.type)) { get set }, which a let cannot satisfy", at: at)
                return nil
            }
            if field.accessRank < requiredWitnessAccess(type, program) {
                reportMissingWitness(type, program, requirement: "var \(requirement.name) as visible as the protocol and the type", at: at)
                return nil
            }
            return .field(index)
        }
        if let getter = table?.computed[requirement.name] {
            guard sameType(getter.result, requirement.type) else {
                reportMissingWitness(type, program, requirement: "var \(requirement.name): \(solver.describe(requirement.type))", at: at)
                return nil
            }
            if requirement.isSettable, table?.setters[requirement.name] == nil {
                reportMissingWitness(type, program, requirement: "var \(requirement.name): \(solver.describe(requirement.type)) { get set }, which a get-only property cannot satisfy", at: at)
                return nil
            }
            if getterAccessRank(getter) < requiredWitnessAccess(type, program) {
                reportMissingWitness(type, program, requirement: "var \(requirement.name) as visible as the protocol and the type", at: at)
                return nil
            }
            return .getter(getter)
        }
        if !requirement.isSettable, let fallback = program.extensionMembers.computed[requirement.name] {
            return .extensionDefault(fallback)
        }
        reportMissingWitness(type, program, requirement: "var \(requirement.name): \(solver.describe(requirement.type))\(requirement.isSettable ? " { get set }" : "")", at: at)
        return nil
    }

    private func methodWitness(for requirement: MethodRequirement, of type: TypeRef, in program: ProgramProtocol, at: Int32) -> MethodWitness? {
        let candidates = (membersTable(of: type)?.methods[requirement.name] ?? []).filter { candidate in
            candidate.parameters.map(\.label) == requirement.labels && candidate.parameters.count == requirement.parameterTypes.count
                && zip(candidate.parameters, requirement.parameterTypes).allSatisfy { sameType($0.variable.type, $1) }
        }
        if let witness = candidates.first {
            guard sameType(witness.result, requirement.result) else {
                reportMissingWitness(type, program, requirement: "func \(requirement.name) returning \(solver.describe(requirement.result))", at: at)
                return nil
            }
            if witness.isMutating, !requirement.isMutating {
                reportMissingWitness(type, program, requirement: "func \(requirement.name), which a mutating method cannot satisfy", at: at)
                return nil
            }
            if functionAccessRank(witness) < requiredWitnessAccess(type, program) || witness.isThrowing || witness.isAsync || witness.inoutParameter != nil {
                reportMissingWitness(type, program, requirement: "func \(requirement.name), which a private, throwing, async or inout method cannot satisfy", at: at)
                return nil
            }
            return .method(witness)
        }
        if membersTable(of: type)?.genericMethods[requirement.name] != nil {
            report(.unsupportedSyntax, at: at, item: "generic method \(requirement.name) as the witness of a requirement of \(program.name)", alternative: "write the method with the requirement's own types")
            return nil
        }
        if let fallback = program.extensionMembers.methods[requirement.name]?.first(where: { matches($0, requirement) }) {
            return .extensionDefault(fallback)
        }
        reportMissingWitness(type, program, requirement: "func \(requirement.name)", at: at)
        return nil
    }

    private func requiredWitnessAccess(_ type: TypeRef, _ program: ProgramProtocol) -> AccessRank {
        let protocolAccess = topLevelAccessRank(program.node.modifiers)
        let typeAccess = nominalIdentity(solver.shallow(type)).flatMap { nominalDeclarations[$0]?.asProtocol(WithModifiersSyntax.self) }
            .map { topLevelAccessRank($0.modifiers) } ?? .internal
        return min(protocolAccess, typeAccess)
    }

    private func functionAccessRank(_ function: FunctionDecl) -> AccessRank {
        if function.isPrivate { return .private }
        if function.isPublic { return .public }
        return function.isBelowInternalAccess ? .fileprivate : .internal
    }

    private func reportMissingWitness(_ type: TypeRef, _ program: ProgramProtocol, requirement: String, at: Int32) {
        report(
            .typeMismatch,
            at: at,
            item: "type '\(typeName(of: type))' does not conform to protocol '\(program.name)'",
            alternative: "add \(requirement)"
        )
    }

    private func getterDispatchBody(_ program: ProgramProtocol, _ requirement: PropertyRequirement, fallback: FunctionDecl?, witness: (Int) -> PropertyWitness?) -> [Stmt] {
        let function = requirement.getter
        guard let selfVariable = function.selfVariable else { return [] }
        let at = function.position
        let selfValue = Expr(.variable(selfVariable), type: program.type, position: at)
        var cases: [SwitchCase] = []
        for (index, enumCase) in program.existential.cases.enumerated() {
            guard let type = enumCase.payload.first?.type, let found = witness(index), found.isOwnWitness else { continue }
            let payload = Variable(name: "", isMutable: false, type: type, owner: function)
            let payloadValue = Expr(.variable(payload), type: type, position: at)
            let value: Expr = switch found {
            case .field(let field): Expr(.field(objectContents(payloadValue), field), type: requirement.type, position: at)
            case .getter(let getter): Expr(.call(getter, [payloadValue]), type: requirement.type, position: at)
            case .extensionDefault(let getter): Expr(.call(getter, [selfValue]), type: requirement.type, position: at)
            }
            cases.append(SwitchCase(patterns: [.enumCase(index, [.binding(payload)])], guardCondition: nil, body: [.returnValue(value, position: at)]))
        }
        let otherwise = fallback.map { Expr(.call($0, [selfValue]), type: requirement.type, position: at) } ?? unreachableValue(requirement.type, at: at)
        return switchWithFallback(selfValue, cases, otherwise: [.returnValue(otherwise, position: at)], exhaustive: cases.count == program.existential.cases.count)
    }

    private func unreachableValue(_ type: TypeRef, at: Int32) -> Expr {
        Expr(.forceUnwrap(Expr(.nilLiteral, type: .optional(type), position: at)), type: type, position: at)
    }

    private func switchWithFallback(_ subject: Expr, _ cases: [SwitchCase], otherwise: [Stmt], exhaustive: Bool) -> [Stmt] {
        guard !cases.isEmpty else { return otherwise }
        let all = exhaustive ? cases : cases + [SwitchCase(patterns: [.wildcard], guardCondition: nil, body: otherwise)]
        return [.switchOver(subject, all, target: JumpTarget())]
    }

    private func methodDispatchBody(_ program: ProgramProtocol, _ requirement: MethodRequirement, witness: (Int) -> MethodWitness?) -> [Stmt] {
        let function = requirement.dispatch
        guard let selfVariable = function.selfVariable else { return [] }
        let at = function.position
        let arguments = function.parameters.map { Expr(.variable($0.variable), type: $0.variable.type, position: at) }
        let selfValue = Expr(.variable(selfVariable), type: program.type, position: at)
        let fallback = program.extensionMembers.methods[requirement.name]?.first { matches($0, requirement) }
        let otherwise = fallback.map { Expr(.call($0, [selfValue] + arguments), type: function.result, position: at) } ?? unreachableValue(function.result, at: at)
        var cases: [SwitchCase] = []
        for (index, enumCase) in program.existential.cases.enumerated() {
            guard let type = enumCase.payload.first?.type, case .method(let method)? = witness(index) else { continue }
            let payload = Variable(name: "", isMutable: false, type: type, owner: function)
            let payloadValue = Expr(.variable(payload), type: type, position: at)
            if method.isMutating {
                let copy = Variable(name: "", isMutable: true, type: type, owner: function)
                let copyValue = Expr(.variable(copy), type: type, position: at)
                let result = Variable(name: "", isMutable: false, type: function.result, owner: function)
                cases.append(SwitchCase(patterns: [.enumCase(index, [.binding(payload)])], guardCondition: nil, body: [
                    .declare(copy, payloadValue),
                    .declare(result, Expr(.mutatingCall(method, target: copyValue, arguments), type: function.result, position: at)),
                    .assign(target: selfValue, value: Expr(.enumCase(program.existential, index, [copyValue]), type: program.type, position: at), position: at),
                    .returnValue(Expr(.variable(result), type: function.result, position: at), position: at),
                ]))
                continue
            }
            let body: [Stmt] = [.returnValue(Expr(.call(method, [payloadValue] + arguments), type: function.result, position: at), position: at)]
            cases.append(SwitchCase(patterns: [.enumCase(index, [.binding(payload)])], guardCondition: nil, body: body))
        }
        return switchWithFallback(selfValue, cases, otherwise: [.returnValue(otherwise, position: at)], exhaustive: cases.count == program.existential.cases.count)
    }
}

extension Resolver {
    func protocolMemberBase(_ name: String, of base: Expr, at: Int32) throws -> (base: Expr, table: NominalMembers)? {
        guard !protocolConformances.isEmpty, let identity = nominalIdentity(solver.shallow(base.type)),
              let names = protocolConformances[identity] else { return nil }
        let providers = names.compactMap { programProtocols[$0] }.filter { program in
            guard let table = membersTable(of: program.type) else { return false }
            return table.computed[name] != nil || table.methods[name] != nil
        }
        guard let program = providers.first else { return nil }
        if providers.count > 1 {
            throw failure(.ambiguous, at: at, item: "\(name), which both \(providers.map(\.name).joined(separator: " and ")) provide", alternative: "give the members their own names")
        }
        guard let wrapped = wrapInExistential(base, program), let table = membersTable(of: program.type) else { return nil }
        return (wrapped, table)
    }

    func hasProtocolMember(_ name: String, on type: TypeRef) -> Bool {
        guard !protocolConformances.isEmpty, let identity = nominalIdentity(solver.shallow(type)), let names = protocolConformances[identity] else { return false }
        return names.contains { programProtocols[$0].flatMap { membersTable(of: $0.type) }.map { $0.computed[name] != nil || $0.methods[name] != nil } == true }
    }

    func isExistentialWrap(_ value: Expr) -> Bool {
        if case .enumCase = value.kind { return true }
        return false
    }

    func mentionsProgramExistential(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .array(let element), .optional(let element): mentionsProgramExistential(element)
        case let other: programProtocol(of: other) != nil
        }
    }

    func existentialCast(_ name: String, value: Expr, target: TypeRef, at: Int32) -> Expr? {
        guard name == "is" || name == "as?", let program = programProtocol(of: value.type), programProtocol(of: target) == nil,
              let index = existentialCaseIndex(of: target, in: program), !program.archetypeCases.contains(index) else { return nil }
        let resultType: TypeRef = name == "is" ? .bool : .optional(target)
        let result = Variable(name: "", isMutable: true, type: resultType, owner: currentFunction)
        let payload = Variable(name: "", isMutable: false, type: target, owner: currentFunction)
        let resultRead = Expr(.variable(result), type: resultType, position: at)
        let matched = name == "is" ? boolConstant(true, at: at) : Expr(.optionalWrap(Expr(.variable(payload), type: target, position: at)), type: resultType, position: at)
        let unmatched = name == "is" ? boolConstant(false, at: at) : Expr(.nilLiteral, type: resultType, position: at)
        return Expr(.viewStatements([
            .switchOver(value, [
                SwitchCase(patterns: [.enumCase(index, [.binding(payload)])], guardCondition: nil, body: [.assign(target: resultRead, value: matched, position: at)]),
                SwitchCase(patterns: [.wildcard], guardCondition: nil, body: [.assign(target: resultRead, value: unmatched, position: at)]),
            ], target: JumpTarget()),
        ], result: result), type: resultType, position: at)
    }
}
