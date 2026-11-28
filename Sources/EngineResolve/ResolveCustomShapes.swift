import EngineDiagnostics
import EngineIR
import SwiftSyntax

let customShapeViewAPI = -64
private let shapeAlternative = "declare struct Name: Shape with stored values and one func path(in rect: CGRect) -> Path that only computes the path"

extension Resolver {
    func isShapeStruct(_ structure: StructDecl) -> Bool {
        shapeStructs[ObjectIdentifier(structure)] != nil
    }

    func shapeStruct(of type: TypeRef) -> StructDecl? {
        guard case .structure(let structure) = solver.shallow(type), isShapeStruct(structure) else { return nil }
        return structure
    }

    func customShapeView(_ value: Expr, of structure: StructDecl, at: Int32) throws -> Expr {
        guard let method = members[ObjectIdentifier(structure)]?.methods["path"]?.first else {
            throw failure(.unsupportedSyntax, at: at, item: "Shape \(structure.name) without path(in:)", alternative: shapeAlternative)
        }
        let locals = LoopLocals(resolver: self, at: at)
        let held = locals.variable("$shape", value.type, mutable: false)
        let function = FunctionDecl(name: "closure", position: at)
        function.parent = currentFunction
        allFunctions.append(function)
        let rect = Variable(name: "rect", isMutable: false, type: rectType, owner: function)
        function.parameters = [Parameter(label: nil, variable: rect, defaultValue: nil)]
        function.result = pathType
        let outerFunction = currentFunction
        currentFunction = function
        recordUse(of: held)
        currentFunction = outerFunction
        let call = Expr(.call(method, [locals.read(held), Expr(.variable(rect), type: rectType, position: at)]), type: pathType, position: at)
        function.body = [.returnValue(call, position: at)]
        let closure = Expr(.closure(function), type: function.functionType, position: at)
        let node = locals.variable("", .view)
        let view = Expr(.view(api: customShapeViewAPI, arguments: [closure, integerConstant(0, at: at)]), type: .view, position: at)
        return locals.value([.declare(held, value), locals.assign(node, view)], result: node)
    }

    func customShapeValueView(_ syntax: ExprSyntax) throws -> Expr? {
        guard importsSwiftUI, !shapeStructs.isEmpty else { return nil }
        if let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil,
           case .variable(let variable)? = lookup(reference.baseName.text), let structure = shapeStruct(of: variable.type) {
            let at = position(of: syntax)
            return try customShapeView(try expression(syntax), of: structure, at: at)
        }
        return nil
    }

    func makeShapeInvoker() -> FunctionDecl? {
        guard !shapeStructs.isEmpty else { return nil }
        let function = FunctionDecl(name: "invokeShape", position: 0)
        let closureType = TypeRef.function(parameters: [rectType], result: pathType)
        let closure = Variable(name: "shape", isMutable: false, type: closureType, owner: function)
        let rect = Variable(name: "rect", isMutable: false, type: rectType, owner: function)
        function.parameters = [Parameter(label: nil, variable: closure, defaultValue: nil), Parameter(label: nil, variable: rect, defaultValue: nil)]
        function.result = pathType
        let call = Expr(.closureCall(Expr(.variable(closure), type: closureType, position: 0), [Expr(.variable(rect), type: rectType, position: 0)]), type: pathType, position: 0)
        function.body = [.returnValue(call, position: 0)]
        allFunctions.append(function)
        return function
    }

    func checkShapeStructs() {
        for structure in allStructs {
            guard let position = shapeStructs[ObjectIdentifier(structure)] else { continue }
            checkShapeStruct(structure, at: position)
        }
    }

    private func checkShapeStruct(_ structure: StructDecl, at position: Int32) {
        let table = members[ObjectIdentifier(structure)]
        if table?.computed["animatableData"] != nil || structure.fields.contains(where: { $0.name == "animatableData" }) {
            report(.unsupportedSyntax, at: position, item: "animatableData in the Shape \(structure.name)", alternative: "leave animatableData out; the engine draws each state without interpolating the path")
            return
        }
        guard let methods = table?.methods["path"], methods.count == 1, let method = methods.first,
              method.parameters.count == 1, method.parameters[0].label == "in",
              solver.shallow(method.parameters[0].variable.type) == rectType, isPath(method.result) else {
            report(.unsupportedSyntax, at: position, item: "Shape \(structure.name) without exactly one func path(in rect: CGRect) -> Path", alternative: shapeAlternative)
            return
        }
        if method.isMutating || method.isAsync || method.isThrowing {
            report(.unsupportedSyntax, at: method.position, item: "path(in:) of \(structure.name) that is mutating, async or throwing", alternative: shapeAlternative)
            return
        }
        if let field = structure.fields.first(where: { $0.isStateBox || $0.isBinding || $0.isFocusState || $0.isBindable || $0.storedSettingKey != nil }) {
            report(.unsupportedSyntax, at: position, item: "property wrapper on \(field.name) in the Shape \(structure.name)", alternative: "pass the value in as a plain stored property")
            return
        }
        if let field = structure.fields.first(where: { !isPlainShapeValue($0.type) }) {
            report(.unsupportedType, at: position, item: "stored property \(field.name) of type \(solver.describe(field.type)) in the Shape \(structure.name)", alternative: "store numbers, strings, Bool, colors, geometry, enums, and arrays, optionals and structs of those")
            return
        }
        var visited: Set<ObjectIdentifier> = []
        if let problem = impurity(of: method, visited: &visited) {
            report(.unsupportedSyntax, at: problem.position, item: "\(problem.item) in path(in:) of \(structure.name), which SwiftUI calls during layout as often as it likes", alternative: "compute the path from the shape's stored values and the rect only")
        }
    }

    private func isPlainShapeValue(_ type: TypeRef) -> Bool {
        var visited: Set<ObjectIdentifier> = []
        return isPlainShapeValue(type, visited: &visited)
    }

    private func isPlainShapeValue(_ type: TypeRef, visited: inout Set<ObjectIdentifier>) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .uuid, .date, .substring, .character, .range, .swiftUIValue:
            return true
        case .array(let element), .optional(let element), .sequence(_, let element):
            return isPlainShapeValue(element, visited: &visited)
        case .structure(let structure):
            guard !structure.isClass, !structure.fields.contains(where: { $0.isStateBox || $0.isBinding }) else { return false }
            guard visited.insert(ObjectIdentifier(structure)).inserted else { return true }
            return structure.fields.allSatisfy { isPlainShapeValue($0.type, visited: &visited) }
        case .enumeration(let enumeration):
            guard visited.insert(ObjectIdentifier(enumeration)).inserted else { return true }
            return enumeration.cases.allSatisfy { $0.payload.allSatisfy { isPlainShapeValue($0.type, visited: &visited) } }
        default:
            return false
        }
    }

    private func impurity(of function: FunctionDecl, visited: inout Set<ObjectIdentifier>) -> (item: String, position: Int32)? {
        guard visited.insert(ObjectIdentifier(function)).inserted else { return nil }
        if function.isAsync {
            return ("a call to the async function \(function.name)", function.position)
        }
        for statement in function.body {
            for expression in statement.expressions {
                if let problem = impurity(of: expression, visited: &visited) { return problem }
            }
        }
        return nil
    }

    private func impurity(of expression: Expr, visited: inout Set<ObjectIdentifier>) -> (item: String, position: Int32)? {
        switch expression.kind {
        case .variable(let variable) where isJSONTape(variable):
            return ("JSONDecoder or JSONEncoder", expression.position)
        case .variable(let variable) where (variable.isGlobal || variable.isFileScope) && variable.isMutable && !lazyStaticCells.contains(ObjectIdentifier(variable)):
            return ("the global variable \(variable.name)", expression.position)
        case .builtin(.print, _):
            return ("print", expression.position)
        case .builtin(.uuidRandom, _), .builtin(.taskSleep, _):
            return ("a call with side effects", expression.position)
        case .builtin(.library(let function), _) where function.hasSideEffect:
            return ("a call with side effects", expression.position)
        case .stateValue, .bindingValue, .stateSlot, .projection, .view, .viewScope, .keyedViewScope, .forEachViews, .lazyForEachViews, .lazyRow:
            return ("view state", expression.position)
        case .call(let function, _), .mutatingCall(let function, _, _), .localCall(_, let function, _), .closure(let function), .functionReference(let function):
            if let problem = impurity(of: function, visited: &visited) { return problem }
        case .field:
            for observer in observerFunctions(reachedBy: expression) {
                if let problem = impurity(of: observer, visited: &visited) { return problem }
            }
        case .defaultArgument(let value):
            if let problem = impurity(of: value, visited: &visited) { return problem }
        case .fieldDefault(let field):
            if let value = field.defaultValue, let problem = impurity(of: value, visited: &visited) { return problem }
        default:
            break
        }
        for child in expression.children {
            if let problem = impurity(of: child, visited: &visited) { return problem }
        }
        return nil
    }
}
