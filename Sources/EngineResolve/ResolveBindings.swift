import EngineDiagnostics
import EngineIR
import SwiftSyntax

let supportedProjections = "project a stored var field or an array element, as in $item.done or $items[index]"
let bindingTypeAlternative = "declare the property with @Binding, and pass $name, a projection of it or .constant(value) to it"
private let bindingAsAValue = "pass $name, a projection of it or .constant(value) straight to a control or a child view's @Binding"

extension Resolver {
    func bindingMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        guard case .stateBox(let value) = solver.shallow(base.type) else {
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)")
        }
        if name == "wrappedValue" {
            return Expr(.bindingValue(base), type: value, position: at)
        }
        if name == "projectedValue" {
            throw failure(.unsupportedMember, at: at, item: "\(name) of a binding", alternative: "pass the binding itself")
        }
        if name == "transaction" || name == "animation" {
            throw failure(.unsupportedMember, at: at, item: "\(name) of a binding, which is Binding's own member and not a projection", alternative: supportedProjections)
        }
        if case .structure(let object) = solver.shallow(value), let storage = object.classStorage {
            let reference = Expr(.bindingValue(base), type: value, position: at)
            return try bindingMember(name, base: Expr(reference.kind, type: .stateBox(.structure(storage)), position: at), at: at)
        }
        switch solver.shallow(value) {
        case .structure(let structure):
            if let index = structure.fields.firstIndex(where: { $0.name == name && !$0.isStateBox }) {
                let field = structure.fields[index]
                try requireAccess(isPrivate: field.isPrivate, in: value, name, at: at)
                if case .structure(let object) = solver.shallow(field.type), let storage = object.classStorage {
                    let reference = Expr(.bindingValue(projected(base, .field(index), type: .stateBox(field.type), at: at)), type: field.type, position: at)
                    return Expr(reference.kind, type: .stateBox(.structure(storage)), position: at)
                }
                guard field.isMutable else {
                    throw failure(.immutableAssignment, at: at, item: "'\(name)' is a let constant, so a binding cannot write it", alternative: "declare it with var")
                }
                try rejectObservedFieldBinding(field, at: at)
                return projected(base, .field(index), type: .stateBox(field.type), at: at)
            }
            let table = members[ObjectIdentifier(structure)]
            if table?.setters[name] != nil {
                throw failure(.unsupportedMember, at: at, item: "binding through computed property \(name) here", alternative: "pass $value.\(name) straight to a control's binding, or \(supportedProjections)")
            }
            if table?.computed[name] != nil {
                throw failure(.unsupportedMember, at: at, item: "binding through computed property \(name)", alternative: supportedProjections)
            }
            if table?.methods[name] != nil {
                throw failure(.unsupportedMember, at: at, item: "method \(name) on a binding", alternative: supportedProjections)
            }
            throw failure(.unknownName, at: at, item: "\(structure.name).\(name)")
        case .optional:
            throw failure(.typeMismatch, at: at, item: "\(solver.describe(base.type)) has no member \(name), because its value is optional", alternative: "unwrap the value first, as in if let item { ... }")
        case .variable where solver.isPoisoned(value):
            throw ResolveAbort()
        default:
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)", alternative: supportedProjections)
        }
    }

    func bindingMethodCall(_ name: String, base: Expr, at: Int32) -> ResolveAbort {
        if case .stateBox(let value) = solver.shallow(base.type), case .structure(let structure) = solver.shallow(value),
           structure.fields.contains(where: { $0.name == name && !$0.isStateBox }) {
            return failure(.unsupportedSyntax, at: at, item: "call through a binding to \(name)", alternative: supportedProjections)
        }
        return failure(.unsupportedMember, at: at, item: "method \(name) on \(solver.describe(base.type))", alternative: supportedProjections)
    }

    func bindingElement(_ base: Expr, _ argument: LabeledExprSyntax, at: Int32) throws -> Expr {
        if case .stateBox(let value) = solver.shallow(base.type), solver.isPoisoned(value) { throw ResolveAbort() }
        guard case .stateBox(let value) = solver.shallow(base.type), case .array(let element) = solver.shallow(value) else {
            throw failure(.unsupportedMember, at: at, item: "subscript on \(solver.describe(base.type))", alternative: supportedProjections)
        }
        guard argument.label == nil else {
            throw failure(.unsupportedMember, at: at, item: "subscript argument \(argument.label?.text ?? "")", alternative: supportedProjections)
        }
        let index = try coerce(try expression(argument.expression, expected: .int), to: .int, syntax: argument.expression)
        return projected(base, .index(index), type: .stateBox(element), at: at)
    }

    func elementBinding(_ base: Expr, index: Expr, element: TypeRef, at: Int32) -> Expr {
        projected(base, .index(index), type: .stateBox(element), at: at)
    }

    private func projected(_ base: Expr, _ step: ProjectionStep, type: TypeRef, at: Int32) -> Expr {
        if case .projection(let root, let steps) = base.kind {
            return Expr(.projection(root, steps + [step]), type: type, position: at)
        }
        return Expr(.projection(base, [step]), type: type, position: at)
    }

    func bindingOptionalAccess(_ base: Expr, at: Int32) -> ResolveAbort? {
        guard case .stateBox = solver.shallow(base.type) else { return nil }
        return failure(.unsupportedSyntax, at: at, item: "optional chain or force unwrap through \(solver.describe(base.type))", alternative: supportedProjections)
    }

    func constantBinding(_ arguments: CallArguments?, wrapped: TypeRef, at: Int32) throws -> Expr {
        guard let arguments, arguments.items.count == 1, let argument = arguments.items.first, argument.label == nil else {
            throw failure(.wrongArguments, at: at, item: ".constant takes one unlabeled value")
        }
        let value = try coerce(try expression(argument.value, expected: wrapped), to: wrapped, syntax: argument.value)
        return Expr(.constantBinding(value), type: .stateBox(wrapped), position: at)
    }

    func unsupportedBindingConstruction(_ name: String?, at: Int32) -> ResolveAbort {
        if name == "constant" {
            return failure(.unsupportedSyntax, at: at, item: "Binding.constant", alternative: "write .constant(value) where a binding is expected")
        }
        guard let name else {
            return failure(.unsupportedSyntax, at: at, item: "Binding(get:set:) here, or another Binding initializer", alternative: computedBindingAlternative)
        }
        return failure(.unsupportedSyntax, at: at, item: "Binding.\(name)", alternative: "bind to @State or @Binding with $name, or use .constant(value)")
    }

    func parameterType(_ syntax: TypeSyntax) throws -> TypeRef {
        guard importsSwiftUI, let named = syntax.as(IdentifierTypeSyntax.self), named.name.text == "Binding", nominalType(named: "Binding") == nil,
              let arguments = named.genericArgumentClause?.arguments, arguments.count == 1,
              case .type(let wrapped) = arguments.first?.argument else {
            return try resolveType(syntax)
        }
        return .stateBox(try resolveType(wrapped))
    }

    func rejectBindingsUsedAsValues(in functions: [FunctionDecl]) {
        for function in functions {
            for statement in function.body {
                checkBindingUse(in: statement)
            }
        }
    }

    private func checkBindingUse(in statement: Stmt) {
        switch statement {
        case .assign(let target, let value, _):
            checkBindingUse(target, allowed: false)
            checkBindingUse(value, allowed: isStateBoxField(target))
        case .expression(let value):
            checkBindingUse(value, allowed: false)
        case .declare(let variable, let value):
            checkBindingUse(value, allowed: internalBindingLocals.contains(ObjectIdentifier(variable)))
        default:
            for expression in statement.expressions {
                checkBindingUse(expression, allowed: false)
            }
        }
    }

    private func isStateBoxField(_ target: Expr) -> Bool {
        guard case .field(let base, let index) = target.kind, case .structure(let structure) = solver.shallow(base.type) else { return false }
        return structure.fields[index].isStateBox
    }

    private func checkBindingUse(_ expression: Expr, allowed: Bool) {
        if !allowed, case .stateBox = solver.shallow(expression.type) {
            report(.unsupportedSyntax, at: expression.position, item: "\(solver.describe(expression.type)) used as a value", alternative: bindingAsAValue)
            return
        }
        switch expression.kind {
        case .fieldDefault, .defaultArgument, .stateSlot, .closure:
            return
        case .view(_, let arguments):
            for argument in arguments.compactMap({ $0 }) {
                checkBindingUse(argument, allowed: true)
            }
        case .structInit(let structure, let values):
            for (field, value) in zip(structure.fields, values) {
                checkBindingUse(value, allowed: field.isStateBox)
            }
        case .stateValue(let base), .bindingValue(let base):
            checkBindingUse(base, allowed: true)
        case .call(let function, let arguments):
            let offset = arguments.count - function.parameters.count
            for (index, argument) in arguments.enumerated() {
                let parameter = index >= offset ? function.parameters[index - offset] : nil
                let takesBinding = parameter.map { if case .stateBox = solver.shallow($0.variable.type) { true } else { false } } ?? false
                checkBindingUse(argument, allowed: takesBinding)
            }
        case .projection(let base, let steps):
            checkBindingUse(base, allowed: true)
            for index in steps.compactMap(\.index) {
                checkBindingUse(index, allowed: false)
            }
        case .viewStatements(let body, _):
            for statement in body {
                checkBindingUse(in: statement)
            }
        default:
            for child in expression.children {
                checkBindingUse(child, allowed: false)
            }
        }
    }
}
