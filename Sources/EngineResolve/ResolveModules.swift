import EngineBytecode
import EngineDiagnostics
import EngineIR
import EngineParse
import SwiftSyntax

struct TopLevelOrigin {
    let file: Int
    let isPublic: Bool
    let position: Int32
}

extension Resolver {
    var hasPackageModules: Bool {
        !packageModuleNames.isEmpty
    }

    var currentModule: String? {
        module(ofFile: currentFileIndex)
    }

    func module(ofFile index: Int) -> String? {
        files.indices.contains(index) ? files[index].module : nil
    }

    func moduleDescription(_ module: String?) -> String {
        module.map { "module \($0)" } ?? "the program"
    }

    func isPublicAccess(_ modifiers: DeclModifierListSyntax) -> Bool {
        hasModifier("public", modifiers)
    }

    func isVisibleAcrossModules(declaredIn file: Int?, isPublic: Bool) -> Bool {
        guard hasPackageModules, let file else { return true }
        let owner = module(ofFile: file)
        if owner == currentModule { return isPublic || !isResolvingPublicDefault }
        guard isPublic, let owner else { return false }
        return fileImports[currentFileIndex].contains(owner)
    }

    func isHiddenTopLevelName(_ name: String) -> Bool {
        guard hasPackageModules, let origin = topLevelOrigins[name] else { return false }
        return !isVisibleAcrossModules(declaredIn: origin.file, isPublic: origin.isPublic)
    }

    func isVisibleMember(_ function: FunctionDecl) -> Bool {
        isVisibleAcrossModules(declaredIn: functionFile[ObjectIdentifier(function)], isPublic: function.isPublic)
    }

    func requireModuleAccess(declaredIn file: Int?, isPublic: Bool, _ name: String, at: Int32) throws {
        guard !isVisibleAcrossModules(declaredIn: file, isPublic: isPublic), let file else { return }
        let owner = module(ofFile: file)
        guard let owner else {
            throw failure(.unknownName, at: at, item: "\(name), declared in the program, which a package cannot see", alternative: "pass the value to a public function of the package")
        }
        if owner == currentModule {
            throw failure(.unsupportedMember, at: at, item: "\(name), which is internal, in the default value of a public function", alternative: "use a public declaration or a literal in the default value")
        }
        if !fileImports[currentFileIndex].contains(owner) {
            throw failure(.unknownName, at: at, item: "\(name), declared in module \(owner), which this file does not import", alternative: "add import \(owner)")
        }
        throw failure(
            .unsupportedMember,
            at: at,
            item: "\(name) is inaccessible due to its internal protection level in module \(owner)",
            alternative: "use a public declaration of \(owner)"
        )
    }

    func collectModuleOrigins(_ parsedFiles: [ParsedFile]) {
        guard hasPackageModules else { return }
        let order = parsedFiles.indices.sorted { lhs, rhs in
            (parsedFiles[lhs].module == nil ? 1 : 0, lhs) < (parsedFiles[rhs].module == nil ? 1 : 0, rhs)
        }
        for index in order {
            withFileContext(index) {
                for declaration in topLevelDeclarations(of: parsedFiles[index]) {
                    recordTopLevelOrigins(of: declaration, file: index)
                }
                for (name, at) in topLevelGuardBindings(of: parsedFiles[index]) {
                    record(name, origin: TopLevelOrigin(file: index, isPublic: false, position: at), in: &topLevelOrigins, describing: name)
                }
            }
        }
        var extensionMembers: [String: TopLevelOrigin] = [:]
        for index in order {
            withFileContext(index) {
                let privateTypes = privateTypeNames(of: parsedFiles[index])
                for declaration in topLevelDeclarations(of: parsedFiles[index]) {
                    recordExtensionMemberOrigins(of: declaration, file: index, privateTypes: privateTypes, into: &extensionMembers)
                }
            }
        }
        rejectReservedModuleNames(parsedFiles)
        rejectImportsOfTypesNamedLikeLibraryTypes(parsedFiles)
        rejectImportCycles(parsedFiles)
    }

    private func topLevelGuardBindings(of file: ParsedFile) -> [(String, Int32)] {
        file.tree.statements.flatMap { item -> [(String, Int32)] in
            guard case .stmt(let statement) = item.item, let guardStatement = statement.as(GuardStmtSyntax.self) else { return [] }
            return guardStatement.conditions.compactMap { condition in
                guard case .optionalBinding(let binding) = condition.condition,
                      let identifier = binding.pattern.as(IdentifierPatternSyntax.self) else { return nil }
                return (identifier.identifier.text, position(of: identifier))
            }
        }
    }

    private func privateTypeNames(of file: ParsedFile) -> Set<String> {
        Set(topLevelDeclarations(of: file).compactMap { declaration -> String? in
            guard let modifiers = declaration.asProtocol(WithModifiersSyntax.self)?.modifiers,
                  hasModifier("private", modifiers) || hasModifier("fileprivate", modifiers) else { return nil }
            return nominalName(of: declaration) ?? declaration.as(ProtocolDeclSyntax.self)?.name.text
        })
    }

    private func topLevelDeclarations(of file: ParsedFile) -> [DeclSyntax] {
        file.tree.statements.compactMap { item in
            if case .decl(let declaration) = item.item { return declaration }
            return nil
        }
    }

    private func recordTopLevelOrigins(of declaration: DeclSyntax, file: Int) {
        guard let modifiers = declaration.asProtocol(WithModifiersSyntax.self)?.modifiers,
              !hasModifier("private", modifiers), !hasModifier("fileprivate", modifiers) else { return }
        let isPublic = isPublicAccess(modifiers)
        for (name, at) in topLevelNames(of: declaration) {
            record(name, origin: TopLevelOrigin(file: file, isPublic: isPublic, position: at), in: &topLevelOrigins, describing: name)
        }
    }

    private func topLevelNames(of declaration: DeclSyntax) -> [(String, Int32)] {
        if let node = declaration.as(StructDeclSyntax.self) { return [(node.name.text, position(of: node.name))] }
        if let node = declaration.as(EnumDeclSyntax.self) { return [(node.name.text, position(of: node.name))] }
        if let node = declaration.as(ClassDeclSyntax.self) { return [(node.name.text, position(of: node.name))] }
        if let node = declaration.as(ProtocolDeclSyntax.self) { return [(node.name.text, position(of: node.name))] }
        if let node = declaration.as(TypeAliasDeclSyntax.self) { return [(node.name.text, position(of: node.name))] }
        if let node = declaration.as(FunctionDeclSyntax.self) { return [(node.name.text, position(of: node.name))] }
        if let node = declaration.as(VariableDeclSyntax.self) {
            return node.bindings.compactMap { binding in
                binding.pattern.as(IdentifierPatternSyntax.self).map { ($0.identifier.text, position(of: $0)) }
            }
        }
        return []
    }

    private func recordExtensionMemberOrigins(of declaration: DeclSyntax, file: Int, privateTypes: Set<String>, into origins: inout [String: TopLevelOrigin]) {
        guard let node = declaration.as(ExtensionDeclSyntax.self), let extended = node.extendedType.as(IdentifierTypeSyntax.self) else { return }
        let owner = extended.name.text
        guard !privateTypes.contains(owner) else { return }
        if let origin = topLevelOrigins[owner], module(ofFile: origin.file) != module(ofFile: file) {
            report(
                .unsupportedSyntax,
                at: position(of: node),
                item: "extension of \(owner), declared in \(moduleDescription(module(ofFile: origin.file)))",
                alternative: "write a free function that takes the value, or add the member to \(moduleDescription(module(ofFile: origin.file)))"
            )
            return
        }
        guard topLevelOrigins[owner] == nil else { return }
        for member in node.memberBlock.members {
            guard let modifiers = member.decl.asProtocol(WithModifiersSyntax.self)?.modifiers,
                  !hasModifier("private", modifiers), !hasModifier("fileprivate", modifiers) else { continue }
            for (name, at) in memberNames(of: member.decl) {
                let origin = TopLevelOrigin(file: file, isPublic: isPublicAccess(modifiers), position: at)
                record("\(owner).\(name)", origin: origin, in: &origins, describing: "\(owner).\(name)")
            }
        }
    }

    private func memberNames(of declaration: DeclSyntax) -> [(String, Int32)] {
        if let node = declaration.as(FunctionDeclSyntax.self) { return [(node.name.text, position(of: node.name))] }
        if let node = declaration.as(VariableDeclSyntax.self) {
            return node.bindings.compactMap { binding in
                binding.pattern.as(IdentifierPatternSyntax.self).map { ($0.identifier.text, position(of: $0)) }
            }
        }
        return []
    }

    private func record(_ key: String, origin: TopLevelOrigin, in origins: inout [String: TopLevelOrigin], describing name: String) {
        guard let existing = origins[key] else {
            origins[key] = origin
            return
        }
        let existingModule = module(ofFile: existing.file)
        let newModule = module(ofFile: origin.file)
        guard existingModule != newModule else { return }
        report(
            .ambiguous,
            at: origin.position,
            item: "\(name), also declared in \(moduleDescription(existingModule))",
            alternative: "give it another name; the engine needs each top-level name, and each member added to a library type, to be unique across a program and the packages it uses"
        )
    }

    func isPackageModuleImport(_ module: String) -> Bool {
        packageModuleNames.contains(module) && module != currentModule
    }
}

extension Resolver {
    func visibleGenericDeclaration(_ name: String) -> DeclSyntax? {
        isHiddenTopLevelName(name) ? nil : genericDeclarations[name]
    }

    func visibleGenericGlobalFunction(_ name: String) -> GenericFunctionTemplate? {
        isHiddenTopLevelName(name) ? nil : genericGlobalFunctions[name]
    }

    func visibleProgramProtocol(_ name: String) -> ProgramProtocol? {
        isHiddenTopLevelName(name) || isPrivateProtocolOfAnotherFile(name) ? nil : programProtocols[name]
    }

    func rejectsConformanceAcrossModules(to name: String, at: Int32) -> Bool {
        if isPrivateProtocolOfAnotherFile(name) {
            report(.unknownName, at: at, item: "\(name), a private protocol of another file")
            return true
        }
        guard hasPackageModules, let origin = topLevelOrigins[name], module(ofFile: origin.file) != currentModule else { return false }
        report(
            .unsupportedSyntax,
            at: at,
            item: "conformance to \(name), a protocol declared in \(moduleDescription(module(ofFile: origin.file)))",
            alternative: "conform only to protocols the same module declares, or use the package's concrete types"
        )
        return true
    }
}

extension Resolver {
    func requireVisibleTopLevelName(_ name: String, at: Int32) throws {
        guard let origin = topLevelOrigins[name], isHiddenTopLevelName(name) else { return }
        try requireModuleAccess(declaredIn: origin.file, isPublic: origin.isPublic, name, at: at)
    }
}

extension Resolver {
    func visibleSharedGlobalFunctions(_ name: String) -> [FunctionDecl]? {
        guard let declared = globalFunctions[name] else { return nil }
        guard hasPackageModules else { return declared }
        let visible = declared.filter(isVisibleMember)
        return visible.isEmpty ? nil : visible
    }
}

private let reservedModuleNames: Set<String> = [
    "Swift", "SwiftUI", "SwiftUICore", "Foundation", "Charts", "Observation", "Combine", "CoreGraphics", "CoreLocation", "MapKit",
    "AppKit", "UIKit", "Darwin", "Dispatch", "os", "_Concurrency", programModuleName, capabilityModuleName,
]

extension Resolver {
    private func rejectReservedModuleNames(_ parsedFiles: [ParsedFile]) {
        for module in packageModuleNames.sorted() where reservedModuleNames.contains(module) {
            guard let index = parsedFiles.firstIndex(where: { $0.module == module }) else { continue }
            report(.unsupportedSyntax, at: parsedFiles[index].baseOffset, item: "module named \(module), the name of a library module", alternative: "give the package module another name")
        }
    }

    private func rejectImportCycles(_ parsedFiles: [ParsedFile]) {
        var imports: [String: [(module: String, position: Int32)]] = [:]
        for (index, file) in parsedFiles.enumerated() {
            guard let module = file.module else { continue }
            withFileContext(index) {
                for item in file.tree.statements {
                    guard case .decl(let declaration) = item.item, let node = declaration.as(ImportDeclSyntax.self) else { continue }
                    let imported = text(of: node.path)
                    if packageModuleNames.contains(imported), imported != module, imports[module]?.contains(where: { $0.module == imported }) != true {
                        imports[module, default: []].append((imported, position(of: node)))
                    }
                }
            }
        }
        for (module, edges) in imports.sorted(by: { $0.key < $1.key }) {
            for edge in edges where reaches(edge.module, module, through: imports) {
                report(.unsupportedSyntax, at: edge.position, item: "import \(edge.module), which imports \(module) back", alternative: "move what both modules need into one of them")
            }
        }
    }

    private func reaches(_ start: String, _ target: String, through imports: [String: [(module: String, position: Int32)]]) -> Bool {
        var seen: Set<String> = []
        var pending = [start]
        while let next = pending.popLast() {
            if next == target { return true }
            guard seen.insert(next).inserted else { continue }
            pending += (imports[next] ?? []).map(\.module)
        }
        return false
    }

    func checkPublicSignatures() {
        guard hasPackageModules else { return }
        for function in allFunctions where function.isPublic && functionSpecializationKeys[ObjectIdentifier(function)] == nil {
            guard let file = functionFile[ObjectIdentifier(function)], let module = module(ofFile: file), isPublicOwner(of: function) else { continue }
            let types = function.parameters.map(\.variable.type) + [function.result]
            if let hidden = types.lazy.compactMap({ self.nonPublicType(in: $0) }).first {
                report(.typeMismatch, at: function.position, item: "\(function.name) cannot be public, because its signature uses \(hidden), which is internal to module \(module)", alternative: "make \(hidden) public, or \(function.name) internal")
            }
        }
        for (name, origin) in topLevelOrigins.sorted(by: { $0.key < $1.key }) where origin.isPublic {
            guard let module = module(ofFile: origin.file), let global = mainScope.variables[name], let hidden = nonPublicType(in: global.type) else { continue }
            report(.typeMismatch, at: origin.position, item: "\(name) cannot be public, because its type uses \(hidden), which is internal to module \(module)", alternative: "make \(hidden) public, or \(name) internal")
        }
        for structure in allStructs where publicNominals.contains(ObjectIdentifier(structure)) {
            guard let file = typeFile[ObjectIdentifier(structure)], let module = module(ofFile: file) else { continue }
            for field in structure.fields where field.accessRank == .public {
                guard let hidden = nonPublicType(in: field.type) else { continue }
                report(.typeMismatch, at: fieldPositions[ObjectIdentifier(field)] ?? 0, item: "\(field.name) cannot be public, because its type uses \(hidden), which is internal to module \(module)", alternative: "make \(hidden) public, or \(field.name) internal")
            }
        }
    }

    private func isPublicOwner(of function: FunctionDecl) -> Bool {
        let owner = staticFunctionOwners[ObjectIdentifier(function)] ?? function.selfVariable?.type
        guard let owner, let identity = nominalIdentity(solver.shallow(owner)) else { return true }
        return publicNominals.contains(identity)
    }

    private func nonPublicType(in type: TypeRef, depth: Int = 0) -> String? {
        guard depth < maximumNestingOfTypes else { return nil }
        switch solver.shallow(type) {
        case .array(let element), .optional(let element), .stateBox(let element), .sequence(_, let element):
            return nonPublicType(in: element, depth: depth + 1)
        case .function(let parameters, let result):
            return (parameters + [result]).lazy.compactMap { self.nonPublicType(in: $0, depth: depth + 1) }.first
        case .structure(let structure):
            return nonPublicNominal(ObjectIdentifier(structure), name: structure.name)
        case .enumeration(let enumeration):
            return nonPublicNominal(ObjectIdentifier(enumeration), name: enumeration.name)
        default:
            return nil
        }
    }

    private func nonPublicNominal(_ identity: ObjectIdentifier, name: String) -> String? {
        guard let file = typeFile[identity], module(ofFile: file) != nil, !publicNominals.contains(identity),
              specializationKeys[identity] == nil, !archetypes.contains(identity) else { return nil }
        return name
    }
}

extension Resolver {
    private func rejectImportsOfTypesNamedLikeLibraryTypes(_ parsedFiles: [ParsedFile]) {
        var publicNames: [String: [String]] = [:]
        for (name, origin) in topLevelOrigins where origin.isPublic {
            if let module = module(ofFile: origin.file) { publicNames[module, default: []].append(name) }
        }
        for (index, file) in parsedFiles.enumerated() {
            withFileContext(index) {
                var checked: Set<String> = []
                for item in file.tree.statements {
                    guard case .decl(let declaration) = item.item, let node = declaration.as(ImportDeclSyntax.self) else { continue }
                    let imported = text(of: node.path)
                    guard isPackageModuleImport(imported), checked.insert(imported).inserted else { continue }
                    guard let name = (publicNames[imported] ?? []).filter(isKnownLibraryTypeName).min() else { continue }
                    report(
                        .ambiguous,
                        at: position(of: node),
                        item: "import \(imported), whose public \(name) is named like a library type this file imports, where Swift picks between the two by overload and the engine cannot",
                        alternative: "give the package's \(name) a name of its own, such as DS\(name)"
                    )
                }
            }
        }
    }
}

extension Resolver {
    func isReachedThroughAConformance(_ name: String, on type: TypeRef) -> Bool {
        guard let identity = nominalIdentity(solver.shallow(type)) else { return false }
        if name == "==" { return equatableDeclarations[identity] != nil }
        return comparableDeclarations[identity] != nil
    }
}

extension Resolver {
    func checkStandardWitnessAccess() {
        for structure in allStructs where publicNominals.contains(ObjectIdentifier(structure)) {
            checkOperatorWitnessAccess(of: .structure(structure))
        }
        for enumeration in allEnums where publicNominals.contains(ObjectIdentifier(enumeration)) {
            checkOperatorWitnessAccess(of: .enumeration(enumeration))
        }
    }

    private func checkOperatorWitnessAccess(of type: TypeRef) {
        for (name, protocolName) in [("==", "Equatable"), ("<", "Comparable")] where isReachedThroughAConformance(name, on: type) {
            let candidates = membersTable(of: type)?.staticMethods[name] ?? []
            for function in candidates where !function.isPublic && function.parameters.count == 2 {
                report(
                    .typeMismatch,
                    at: function.position,
                    item: "operator function \(name) must be declared public, because it matches a requirement of Equatable or Comparable on the public type \(typeName(of: type))",
                    alternative: "declare it public static func \(name), as \(protocolName) requires"
                )
            }
        }
    }

    func collectPrivateProtocols(_ parsedFiles: [ParsedFile]) {
        guard parsedFiles.count > 1 else { return }
        for (index, file) in parsedFiles.enumerated() {
            for item in file.tree.statements {
                guard case .decl(let declaration) = item.item, let node = declaration.as(ProtocolDeclSyntax.self),
                      hasModifier("private", node.modifiers) || hasModifier("fileprivate", node.modifiers) else { continue }
                privateProtocolFiles[node.name.text] = index
            }
        }
    }

    func isPrivateProtocolOfAnotherFile(_ name: String) -> Bool {
        guard let file = privateProtocolFiles[name] else { return false }
        return file != currentFileIndex
    }
}

extension Resolver {
    func isModuleBundle(_ value: ViewCallValue) -> Bool {
        guard case .valueMember(let base, "module") = value else { return false }
        return base == nil || base == "Bundle"
    }

    func moduleBundleArgument(at: Int32) throws -> Expr {
        guard let module = currentModule else {
            throw failure(.unsupportedMember, at: at, item: "Bundle.module outside a package module", alternative: "only a package with resources has Bundle.module; a program's own code has no resources")
        }
        guard let index = resourceModules.firstIndex(of: module) else {
            throw failure(.unsupportedMember, at: at, item: "Bundle.module in module \(module), which has no resources", alternative: "add the package's resources, or leave the bundle out")
        }
        guard !isResolvingPublicDefault else {
            throw failure(.unsupportedMember, at: at, item: "Bundle.module, which is internal, in the default value of a public function", alternative: "pass the localized text or the color from inside the function instead")
        }
        return Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
    }
}
