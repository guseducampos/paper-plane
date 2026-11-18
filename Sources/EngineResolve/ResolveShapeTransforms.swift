import EngineDiagnostics
import EngineIR
import SwiftSyntax

let shapeTransformViewAPI = -61
let strokeStyleViewAPI = -62
let styledStrokeViewAPI = -63
let chartLineStyleViewAPI = -65
let transformedShapeTypeName = "_EngineShape"
private let strokeStyleLabels = ["lineWidth", "lineCap", "lineJoin", "miterLimit", "dash", "dashPhase"]
private let lineCapNames = ["butt", "round", "square"]
private let lineJoinNames = ["miter", "round", "bevel"]
private let strokeStyleAlternative = "write StrokeStyle(lineWidth:lineCap:lineJoin:miterLimit:dash:dashPhase:) in the call, with any of those labels in that order"

enum ShapeTransformKind: Int {
    case trim
    case strokeWithStyle
    case strokeWithLineWidth
}

extension Resolver {
    func isShapeReceiver(_ concreteType: String?) -> Bool {
        guard let concreteType else { return false }
        return swiftUIShapeTypes[concreteType] != nil || concreteType == transformedShapeTypeName
    }

    func isShapeReturningMethod(_ name: String, _ call: FunctionCallExprSyntax) -> Bool {
        let labels = call.arguments.map { $0.label?.text }
        switch name {
        case "trim": return isOrderedSubset(labels, of: ["from", "to"])
        case "stroke": return labels.isEmpty || labels == ["lineWidth"] || labels == ["style"]
        default: return false
        }
    }

    func shapeTransform(_ name: String, receiver: Expr, call: FunctionCallExprSyntax, at: Int32) throws -> (expression: Expr, concreteType: String?)? {
        guard call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty else { return nil }
        let arguments = Array(call.arguments)
        let labels = arguments.map { $0.label?.text }
        switch (name, labels) {
        case ("trim", _) where isOrderedSubset(labels, of: ["from", "to"]):
            let from = try labeledNumber(arguments, "from", default: 0)
            let to = try labeledNumber(arguments, "to", default: 1)
            return (transformedShape(receiver, .trim, numbers: [from, to], style: nil, at: at), transformedShapeTypeName)
        case ("stroke", []), ("stroke", ["lineWidth"]):
            let width = try labeledNumber(arguments, "lineWidth", default: 1)
            return (transformedShape(receiver, .strokeWithLineWidth, numbers: [width, zeroNumber(at: at)], style: nil, at: at), transformedShapeTypeName)
        case ("stroke", ["style"]):
            let style = try strokeStyleNode(arguments[0].expression)
            let zero = zeroNumber(at: at)
            return (transformedShape(receiver, .strokeWithStyle, numbers: [zero, zero], style: style, at: at), transformedShapeTypeName)
        case ("stroke", [nil, "style"]), ("stroke", [nil, "style", "antialiased"]):
            return (try styledStroke(receiver, call: call, arguments: arguments, at: at), nil)
        default:
            return nil
        }
    }

    private func isOrderedSubset(_ labels: [String?], of allowed: [String]) -> Bool {
        var next = 0
        for label in labels {
            guard let label, let index = allowed[next...].firstIndex(of: label) else { return false }
            next = index + 1
        }
        return true
    }

    private func zeroNumber(at: Int32) -> Expr {
        Expr(.floatLiteral(0), type: .double, position: at)
    }

    private func labeledNumber(_ arguments: [LabeledExprSyntax], _ label: String, default value: Double) throws -> Expr {
        guard let argument = arguments.first(where: { $0.label?.text == label }) else {
            return Expr(.floatLiteral(value), type: .double, position: 0)
        }
        return try drawingNumber(argument.expression)
    }

    func drawingNumber(_ syntax: ExprSyntax) throws -> Expr {
        let value = try coerce(try expression(syntax, expected: .double), to: .double, syntax: syntax)
        if let number = literalNumber(value), !(abs(number) <= maximumViewNumber) {
            throw failure(.wrongArguments, at: position(of: syntax), item: "view number \(text(of: syntax)) is beyond the limit of 1e9")
        }
        return value
    }

    private func transformedShape(_ receiver: Expr, _ kind: ShapeTransformKind, numbers: [Expr], style: Expr?, at: Int32) -> Expr {
        let arguments: [Expr?] = [receiver, integerConstant(kind.rawValue, at: at)] + numbers + [style]
        return Expr(.view(api: shapeTransformViewAPI, arguments: arguments), type: .view, position: at)
    }

    private func styledStroke(_ receiver: Expr, call: FunctionCallExprSyntax, arguments: [LabeledExprSyntax], at: Int32) throws -> Expr {
        guard let fill = importedAPIs("Shape.fill").first(where: { $0.parameters.first?.label == nil && $0.parameters.first?.hasDefault == false }),
              let contentParameter = fill.parameters.first else {
            throw failure(.unsupportedMember, at: at, item: "stroke(_:style:)")
        }
        let contentSyntax = arguments[0].expression
        let classified = ViewCallArgument(
            label: nil,
            syntax: contentSyntax,
            value: try classify(contentSyntax, hasLocalizedOverload: false, takesRange: false, takesView: false, takesColors: false, convertsSubstring: false)
        )
        let content = try viewArgument(classified, parameter: contentParameter, at: at)
        let style = try strokeStyleNode(arguments[1].expression)
        var antialiased = Expr(.boolLiteral(true), type: .bool, position: at)
        if arguments.count == 3 {
            antialiased = try coerce(try expression(arguments[2].expression, expected: .bool), to: .bool, syntax: arguments[2].expression)
        }
        return Expr(.view(api: styledStrokeViewAPI, arguments: [receiver, content, style, antialiased]), type: .view, position: at)
    }

    func strokeStyleNode(_ syntax: ExprSyntax) throws -> Expr {
        let at = position(of: syntax)
        guard let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(DeclReferenceExprSyntax.self),
              callee.baseName.text == "StrokeStyle", isUnshadowedTypeName("StrokeStyle"), call.trailingClosure == nil else {
            throw failure(.unsupportedMember, at: at, item: "stroke style \(text(of: syntax))", alternative: strokeStyleAlternative)
        }
        let arguments = Array(call.arguments)
        let labels = arguments.map { $0.label?.text }
        guard isOrderedSubset(labels, of: strokeStyleLabels) else {
            throw failure(.unsupportedMember, at: at, item: "StrokeStyle(\(labels.map { "\($0 ?? "_"):" }.joined()))", alternative: strokeStyleAlternative)
        }
        func argument(_ label: String) -> ExprSyntax? {
            arguments.first { $0.label?.text == label }?.expression
        }
        let width = try argument("lineWidth").map(drawingNumber) ?? Expr(.floatLiteral(1), type: .double, position: at)
        let cap = try argument("lineCap").map { try lineEnum($0, names: lineCapNames, type: "CGLineCap") } ?? integerConstant(0, at: at)
        let join = try argument("lineJoin").map { try lineEnum($0, names: lineJoinNames, type: "CGLineJoin") } ?? integerConstant(0, at: at)
        let miter = try argument("miterLimit").map(drawingNumber) ?? Expr(.floatLiteral(10), type: .double, position: at)
        let dash = try argument("dash").map(dashArray) ?? Expr(.arrayLiteral([]), type: .array(.double), position: at)
        let phase = try argument("dashPhase").map(drawingNumber) ?? zeroNumber(at: at)
        return Expr(.view(api: strokeStyleViewAPI, arguments: [width, cap, join, miter, dash, phase]), type: .view, position: at)
    }

    private func lineEnum(_ syntax: ExprSyntax, names: [String], type: String) throws -> Expr {
        let at = position(of: syntax)
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
           member.base == nil || (member.base.map { text(of: $0) } == type && isUnshadowedTypeName(type)),
           let index = names.firstIndex(of: member.declName.baseName.text) {
            return integerConstant(index, at: at)
        }
        throw failure(.unsupportedMember, at: at, item: "\(type) \(text(of: syntax))", alternative: "write one of \(names.map { ".\($0)" }.joined(separator: ", ")) in the call")
    }

    private func dashArray(_ syntax: ExprSyntax) throws -> Expr {
        let value = try coerce(try expression(syntax, expected: .array(.double)), to: .array(.double), syntax: syntax)
        if case .arrayLiteral(let elements) = value.kind {
            for element in elements {
                if let number = literalNumber(element), !(abs(number) <= maximumViewNumber) {
                    throw failure(.wrongArguments, at: element.position, item: "view number \(number) is beyond the limit of 1e9")
                }
            }
        }
        return value
    }
}
