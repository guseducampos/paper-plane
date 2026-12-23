import EngineDiagnostics
import EngineIR
import SwiftSyntax

let foundationJSONTypeNames: Set<String> = ["Data", "JSONDecoder", "DecodingError", "JSONEncoder", "EncodingError"]

private let standardLibraryTypeNames: Set<String> = [
    "Any", "AnyObject", "Int", "Double", "String", "Bool", "Array", "Optional", "Dictionary", "Set", "Character", "Error", "Never", "Void",
    "Substring", "Float", "Task", "Range", "ClosedRange", "Result", "CancellationError",
]

private let importedLibraryTypeNames: Set<String> = Set(["CGFloat", "Binding", "UUID", "Date", "URL", "Color", "Font", "Angle", "Text", "Image", pathTypeName, indexSetTypeName])
    .union(foundationDateTypeNames)
    .union(geometryTypeNames)
    .union(networkTypeNames)
    .union(foundationJSONTypeNames)
    .union(knownUnsupportedTypes)
    .union(swiftUIProtocolNames)
    .union(swiftUIViewNames)
    .union(firstClassValueTypes)

let genericParameterNamesSwiftUIUses: Set<String> = [
    "Content", "Label", "Data", "Value", "Element", "Key", "ID", "Body", "Selection", "Configuration", "Item", "Row", "Destination",
    "Header", "Footer", "Placeholder", "Icon", "Title", "Subtitle", "Actions", "Message", "Background", "Overlay", "Detail", "Sidebar",
]

extension Resolver {
    func isKnownLibraryTypeName(_ name: String) -> Bool {
        standardLibraryTypeNames.contains(name) || libraryProtocolNames.contains(name)
            || (importsSwiftUI && importedLibraryTypeNames.contains(name)) || (importsCharts && chartsTypeNames.contains(name))
            || (importsCapabilities && (capabilityNamespaces.contains { $0.name == name } || name == hostFailureName || name == "MetalShaderView"))
    }

    func isShadowedByProgram(_ name: String) -> Bool {
        if lookup(name) != nil || substitutedGenericParameter(name) != nil { return true }
        guard let found = nominalType(named: name) else { return false }
        return !isEngineDeclaredLibraryType(found)
    }

    func isUnshadowedLibraryName(_ name: String) -> Bool {
        importsSwiftUI && !isShadowedByProgram(name)
    }

    func isUnshadowedTypeName(_ name: String) -> Bool {
        !isShadowedByProgram(name)
    }

    private func isEngineDeclaredLibraryType(_ type: TypeRef) -> Bool {
        guard case .structure(let structure) = type else { return false }
        return structure === taskHandleDeclaration || structure === cancellationErrorDeclaration
    }

    func rejectDeclarationsNamedLikeLibraryTypes(_ tree: SourceFileSyntax) {
        for item in tree.statements {
            guard case .decl(let declaration) = item.item, let function = declaration.as(FunctionDeclSyntax.self),
                  function.name.text.first?.isUppercase == true else { continue }
            report(
                .unsupportedSyntax,
                at: position(of: function.name),
                item: "top-level function \(function.name.text), named like a type",
                alternative: "start the function's name with a lowercase letter, as Swift functions do"
            )
        }
        let finder = GenericParameterFinder(viewMode: .sourceAccurate)
        finder.walk(tree)
        for parameter in finder.found where isKnownLibraryTypeName(parameter.name.text) && !genericParameterNamesSwiftUIUses.contains(parameter.name.text) {
            report(
                .unsupportedSyntax,
                at: position(of: parameter.name),
                item: "generic parameter \(parameter.name.text), named like the library type \(parameter.name.text)",
                alternative: "rename the generic parameter, as in T or Value"
            )
        }
    }
}

private final class GenericParameterFinder: SyntaxVisitor {
    var found: [GenericParameterSyntax] = []

    override func visit(_ node: GenericParameterSyntax) -> SyntaxVisitorContinueKind {
        found.append(node)
        return .skipChildren
    }
}
