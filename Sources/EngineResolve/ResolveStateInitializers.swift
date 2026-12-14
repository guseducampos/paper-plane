import EngineDiagnostics
import EngineIR

extension Resolver {
    func isStateStorageName(_ name: String, of type: TypeRef) -> Bool {
        guard name.hasPrefix("_"), case .structure(let structure) = solver.shallow(type) else { return false }
        let wrapped = String(name.dropFirst())
        return structure.fields.contains { $0.isStateBox && $0.name == wrapped }
    }

    func rejectStateAccessInInitializer(_ field: StructField, of base: Expr, at: Int32) throws {
        guard field.isStateBox, isInitializerSelf(base) else { return }
        throw failure(
            .unsupportedSyntax,
            at: at,
            item: "\(field.name), a \(stateWrapperName(of: field)) property, read or written in an initializer, before SwiftUI installs it",
            alternative: field.isBinding
                ? "assign the binding the initializer receives with self._\(field.name) = \(field.name)"
                : "give the property its initial value where it is declared"
        )
    }

    func stateStorageInInitializer(_ name: String, of structure: StructDecl, base: Expr, at: Int32) throws -> Expr? {
        guard isInitializerSelf(base), isStateStorageName(name, of: .structure(structure)),
              let index = structure.fields.firstIndex(where: { $0.isStateBox && $0.name == String(name.dropFirst()) }) else { return nil }
        let field = structure.fields[index]
        guard field.isBinding else {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "\(name), the storage of a \(stateWrapperName(of: field)) property, in an initializer",
                alternative: "give \(field.name) its initial value where it is declared"
            )
        }
        guard resolvingAssignmentTarget else {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "\(name) read in an initializer",
                alternative: "assign it once with self.\(name) = \(field.name), the Binding the initializer receives"
            )
        }
        return Expr(.field(base, index), type: field.type, position: at)
    }

    private func isInitializerSelf(_ base: Expr) -> Bool {
        guard let initializerSelf, case .variable(let variable) = base.kind else { return false }
        return variable === initializerSelf
    }

    private func stateWrapperName(of field: StructField) -> String {
        if field.isBinding { return "@Binding" }
        if field.isFocusState { return "@\(focusStateWrapper)" }
        if field.storedSettingKey != nil { return "@AppStorage" }
        return "@State"
    }
}

extension Resolver {
    func rejectSelfUsesInStateViewInitializer(_ function: FunctionDecl, structure: StructDecl, selfVariable: Variable, functionsSince firstNew: Int) {
        guard structure.fields.contains(where: \.isStateBox) else { return }
        for statement in function.body {
            for expression in statement.expressions {
                rejectSelfUses(in: expression, selfVariable: selfVariable)
            }
        }
        for nested in allFunctions[min(firstNew, allFunctions.count)...] where nested !== function && nested.captures.contains(where: { $0 === selfVariable }) {
            report(.unsupportedSyntax, at: nested.position, item: "closure capturing self in an initializer of a view with state", alternative: selfUseAlternative)
        }
    }

    private func rejectSelfUses(in expression: Expr, selfVariable: Variable) {
        if case .field(let base, _) = expression.kind, case .variable(let variable) = base.kind, variable === selfVariable {
            return
        }
        if case .variable(let variable) = expression.kind, variable === selfVariable {
            report(.unsupportedSyntax, at: expression.position, item: "self used in an initializer of a view with state, other than to assign its stored properties", alternative: selfUseAlternative)
            return
        }
        for child in expression.children {
            rejectSelfUses(in: child, selfVariable: selfVariable)
        }
    }

    private var selfUseAlternative: String {
        "compute values from the initializer's parameters before assigning them; SwiftUI installs the view's state only after the initializer returns"
    }
}
