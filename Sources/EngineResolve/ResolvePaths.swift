import EngineDiagnostics
import EngineIR
import SwiftSyntax

let pathViewAPI = -60
let pathTypeName = "Path"
private let pathAlternative = "build it with Path(), Path { path in ... }, Path(rect), Path(roundedRect:cornerRadius:), Path(roundedRect:cornerSize:) or Path(ellipseIn:), and move(to:), addLine(to:), addLines(_:), addQuadCurve(to:control:), addCurve(to:control1:control2:), addArc(center:radius:startAngle:endAngle:clockwise:), addRect(_:), addRoundedRect(in:cornerSize:), addEllipse(in:) and closeSubpath()"
private let angleAlternative = "write the angle as .degrees(value) or .radians(value)"

enum PathCommand: Int {
    case move
    case line
    case quadCurve
    case curve
    case arc
    case rect
    case roundedRect
    case ellipse
    case close
    case startRect
    case startRoundedRectWithRadius
    case startRoundedRectWithSize
    case startEllipse
}

extension Resolver {
    var pathDeclaration: StructDecl {
        if let pathStructure { return pathStructure }
        let structure = StructDecl(name: pathTypeName)
        structure.fields = [StructField(name: " segments", isMutable: true, type: .array(.double), hasDefault: false)]
        members[ObjectIdentifier(structure)] = NominalMembers()
        pathStructure = structure
        return structure
    }

    var pathType: TypeRef { .structure(pathDeclaration) }

    func isPathName(_ name: String) -> Bool {
        importsSwiftUI && name == pathTypeName && structs[name] == nil && enums[name] == nil && lookup(name) == nil
    }

    func isPath(_ type: TypeRef) -> Bool {
        guard let pathStructure, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === pathStructure
    }

    func pathView(_ path: Expr, at: Int32) -> Expr {
        let segments = Expr(.field(path, 0), type: .array(.double), position: at)
        return Expr(.view(api: pathViewAPI, arguments: [segments]), type: .view, position: at)
    }

    private func emptyPath(at: Int32) -> Expr {
        Expr(.structInit(pathDeclaration, [Expr(.arrayLiteral([]), type: .array(.double), position: at)]), type: pathType, position: at)
    }

    private func segments(of path: Expr, at: Int32) -> Expr {
        Expr(.field(path, 0), type: .array(.double), position: at)
    }

    private func appending(_ command: PathCommand, to path: Expr, _ operands: [Expr], at: Int32) -> Expr {
        library(.pathAppend, [segments(of: path, at: at), integerConstant(command.rawValue, at: at)] + operands, .void, at: at)
    }

    func pathCall(_ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard isPathName(name) else { return nil }
        let items = callArguments.items
        let labels = items.map(\.label)
        if items.isEmpty {
            return emptyPath(at: at)
        }
        if labels == [nil], items[0].value.is(ClosureExprSyntax.self) {
            let closureType = TypeRef.function(parameters: [pathType, .structure(solver.inoutMarker)], result: pathType)
            let closure = try closureArgument(callArguments, label: nil, type: closureType, name: pathTypeName, at: at)
            let marker = Expr(.structInit(solver.inoutMarker, []), type: .structure(solver.inoutMarker), position: at)
            return Expr(.closureCall(closure, [emptyPath(at: at), marker]), type: pathType, position: at)
        }
        let start: (PathCommand, [Expr])
        switch labels {
        case [nil]:
            start = (.startRect, [try geometryArgument(items[0].value, type: rectType)])
        case ["roundedRect", "cornerRadius"]:
            start = (.startRoundedRectWithRadius, [try geometryArgument(items[0].value, type: rectType), try pathNumber(items[1])])
        case ["roundedRect", "cornerSize"]:
            start = (.startRoundedRectWithSize, [try geometryArgument(items[0].value, type: rectType), try geometryArgument(items[1].value, type: sizeType)])
        case ["ellipseIn"]:
            start = (.startEllipse, [try geometryArgument(items[0].value, type: rectType)])
        default:
            throw failure(.unsupportedMember, at: at, item: "Path(\(labelList(callArguments)))", alternative: pathAlternative)
        }
        let locals = LoopLocals(resolver: self, at: at)
        let made = locals.variable("", pathType)
        return locals.value([
            locals.assign(made, emptyPath(at: at)),
            .expression(appending(start.0, to: locals.read(made), start.1, at: at)),
        ], result: made)
    }

    private func pathNumber(_ argument: CallArgument) throws -> Expr {
        try coerce(try expression(argument.value, expected: .double), to: .double, syntax: argument.value)
    }

    func pathMember(_ name: String, base: Expr, at: Int32) throws -> Expr? {
        guard isPath(base.type) else { return nil }
        throw failure(.unsupportedMember, at: at, item: "Path.\(name)", alternative: "draw the path; reading its bounds or contents is not supported yet")
    }

    func pathMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard isPath(base.type) else { return nil }
        let items = callArguments.items
        let labels = items.map(\.label)
        func point(_ index: Int) throws -> Expr { try geometryArgument(items[index].value, type: pointType) }
        func rect(_ index: Int) throws -> Expr { try geometryArgument(items[index].value, type: rectType) }
        let command: PathCommand
        let operands: [Expr]
        switch (name, labels) {
        case ("move", ["to"]):
            (command, operands) = (.move, [try point(0)])
        case ("addLine", ["to"]):
            (command, operands) = (.line, [try point(0)])
        case ("addQuadCurve", ["to", "control"]):
            (command, operands) = (.quadCurve, [try point(0), try point(1)])
        case ("addCurve", ["to", "control1", "control2"]):
            (command, operands) = (.curve, [try point(0), try point(1), try point(2)])
        case ("addArc", ["center", "radius", "startAngle", "endAngle", "clockwise"]):
            let start = try angleOperands(items[2].value)
            let end = try angleOperands(items[3].value)
            let clockwise = try coerce(try expression(items[4].value, expected: .bool), to: .bool, syntax: items[4].value)
            (command, operands) = (.arc, [try point(0), try pathNumber(items[1]), start.kind, start.value, end.kind, end.value, clockwise])
        case ("addRect", [nil]):
            (command, operands) = (.rect, [try rect(0)])
        case ("addRoundedRect", ["in", "cornerSize"]):
            (command, operands) = (.roundedRect, [try rect(0), try geometryArgument(items[1].value, type: sizeType)])
        case ("addEllipse", ["in"]):
            (command, operands) = (.ellipse, [try rect(0)])
        case ("closeSubpath", []):
            (command, operands) = (.close, [])
        case ("addLines", [nil]):
            try requireMutable(base, at: at, item: "addLines on an immutable Path")
            let points = try geometryArgument(items[0].value, type: .array(pointType))
            return library(.pathAppendLines, [segments(of: base, at: at), points], .void, at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Path.\(name)(\(labelList(callArguments)))", alternative: pathAlternative)
        }
        try requireMutable(base, at: at, item: "\(name) on an immutable Path")
        return appending(command, to: base, operands, at: at)
    }

    private func angleOperands(_ syntax: ExprSyntax) throws -> (kind: Expr, value: Expr) {
        let at = position(of: syntax)
        guard let call = syntax.as(FunctionCallExprSyntax.self), call.trailingClosure == nil, call.arguments.count == 1,
              let argument = call.arguments.first else {
            throw failure(.unsupportedMember, at: at, item: "angle \(text(of: syntax))", alternative: angleAlternative)
        }
        let unit: String?
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self), argument.label == nil {
            let base = member.base?.as(DeclReferenceExprSyntax.self)?.baseName.text
            unit = base == nil || (base == "Angle" && isUnshadowedTypeName("Angle")) ? member.declName.baseName.text : nil
        } else if let callee = call.calledExpression.as(DeclReferenceExprSyntax.self), callee.baseName.text == "Angle", isUnshadowedTypeName("Angle") {
            unit = argument.label?.text
        } else {
            unit = nil
        }
        guard let unit, unit == "degrees" || unit == "radians" else {
            throw failure(.unsupportedMember, at: at, item: "angle \(text(of: syntax))", alternative: angleAlternative)
        }
        let value = try coerce(try expression(argument.expression, expected: .double), to: .double, syntax: argument.expression)
        return (integerConstant(unit == "radians" ? 1 : 0, at: at), value)
    }
}

extension Resolver {
    func pathValueView(_ syntax: ExprSyntax) throws -> Expr? {
        guard importsSwiftUI, pathStructure != nil, isPathValueSyntax(syntax) else { return nil }
        let at = position(of: syntax)
        let value = try expression(syntax)
        guard isPath(value.type) else {
            throw failure(.typeMismatch, at: at, item: "expression \(text(of: syntax)) of type \(solver.describe(value.type)) in a view builder")
        }
        return pathView(value, at: at)
    }

    private func isPathValueSyntax(_ syntax: ExprSyntax) -> Bool {
        if let reference = syntax.as(DeclReferenceExprSyntax.self), reference.argumentNames == nil {
            return returnsPath(named: reference.baseName.text, isCall: false)
        }
        guard let call = syntax.as(FunctionCallExprSyntax.self) else { return false }
        if let callee = call.calledExpression.as(DeclReferenceExprSyntax.self), callee.argumentNames == nil {
            return returnsPath(named: callee.baseName.text, isCall: true)
        }
        if let member = call.calledExpression.as(MemberAccessExprSyntax.self), member.base?.is(DeclReferenceExprSyntax.self) == true,
           member.base?.as(DeclReferenceExprSyntax.self)?.baseName.tokenKind == .keyword(.self),
           case .selfMember(_, let type)? = lookup(member.declName.baseName.text) {
            return membersTable(of: type)?.methods[member.declName.baseName.text]?.allSatisfy { isPath($0.result) } == true
        }
        return false
    }

    private func returnsPath(named name: String, isCall: Bool) -> Bool {
        switch lookup(name) {
        case .variable(let variable)?:
            return !isCall && isPath(variable.type)
        case .selfMember(_, let type)?:
            guard let table = membersTable(of: type) else { return false }
            if isCall { return table.methods[name]?.allSatisfy { isPath($0.result) } == true }
            return table.computed[name].map { isPath($0.result) } == true
        case nil:
            guard isCall, let overloads = globalFunctions[name], !overloads.isEmpty else { return false }
            return overloads.allSatisfy { isPath($0.result) }
        default:
            return false
        }
    }
}
