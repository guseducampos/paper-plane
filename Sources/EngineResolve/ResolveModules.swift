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
        if owner == currentModule { return true }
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
            }
        }
        var extensionMembers: [String: TopLevelOrigin] = [:]
        for index in order {
            withFileContext(index) {
                for declaration in topLevelDeclarations(of: parsedFiles[index]) {
                    recordExtensionMemberOrigins(of: declaration, file: index, into: &extensionMembers)
                }
            }
        }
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

    private func recordExtensionMemberOrigins(of declaration: DeclSyntax, file: Int, into origins: inout [String: TopLevelOrigin]) {
        guard let node = declaration.as(ExtensionDeclSyntax.self), let extended = node.extendedType.as(IdentifierTypeSyntax.self) else { return }
        let owner = extended.name.text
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
        isHiddenTopLevelName(name) ? nil : programProtocols[name]
    }

    func rejectsConformanceAcrossModules(to name: String, at: Int32) -> Bool {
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
