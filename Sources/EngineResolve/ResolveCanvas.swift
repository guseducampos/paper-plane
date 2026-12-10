import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let canvasAlternative = "write Canvas { context, size in ... } and draw paths or Text with context.fill, context.stroke, context.draw, translateBy, scaleBy, rotate, clip, or opacity"

private let staticUnitPoints: [String: (Double, Double)] = [
    "zero": (0, 0),
    "center": (0.5, 0.5),
    "leading": (0, 0.5),
    "trailing": (1, 0.5),
    "top": (0.5, 0),
    "bottom": (0.5, 1),
    "topLeading": (0, 0),
    "topTrailing": (1, 0),
    "bottomLeading": (0, 1),
    "bottomTrailing": (1, 1),
]

extension Resolver {
    var graphicsContextStruct: StructDecl {
        if let graphicsContextStorage { return graphicsContextStorage }
        let structure = StructDecl(name: "GraphicsContext")
        structure.fields = [
            StructField(name: "opacity", isMutable: true, type: .double, hasDefault: false),
            StructField(name: " transforms", isMutable: true, type: .array(.double), hasDefault: false),
        ]
        members[ObjectIdentifier(structure)] = NominalMembers()
        graphicsContextStorage = structure
        return structure
    }

    var graphicsContextType: TypeRef { .structure(graphicsContextStruct) }

    func isGraphicsContext(_ type: TypeRef) -> Bool {
        guard let graphicsContextStorage, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === graphicsContextStorage
    }

    func canvasView(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "trailing closure \(extra.label.text): of Canvas", alternative: canvasAlternative)
        }
        var opaqueSyntax: ExprSyntax?
        var rendererSyntax: ClosureExprSyntax? = call.trailingClosure
        for argument in call.arguments {
            switch argument.label?.text {
            case "opaque" where opaqueSyntax == nil:
                opaqueSyntax = argument.expression
            case "renderer" where rendererSyntax == nil:
                guard let closure = argument.expression.as(ClosureExprSyntax.self) else {
                    throw failure(.unsupportedSyntax, at: position(of: argument), item: "Canvas renderer other than a closure literal", alternative: canvasAlternative)
                }
                rendererSyntax = closure
            default:
                throw failure(.unsupportedMember, at: position(of: argument), item: "Canvas argument \(argument.label?.text ?? "_")", alternative: canvasAlternative)
            }
        }
        guard let rendererSyntax else {
            throw failure(.wrongArguments, at: at, item: "Canvas without a renderer closure", alternative: canvasAlternative)
        }
        let opaqueExpr: Expr
        if let opaqueSyntax {
            opaqueExpr = try coerce(try expression(opaqueSyntax, expected: .bool), to: .bool, syntax: opaqueSyntax)
        } else {
            opaqueExpr = Expr(.boolLiteral(false), type: .bool, position: at)
        }
        let closureFunction = try resolveCanvasRenderer(rendererSyntax, at: position(of: rendererSyntax))
        canvasClosures.append((closureFunction, position(of: rendererSyntax)))
        let closureExpr = Expr(.closure(closureFunction), type: closureFunction.functionType, position: at)
        let opaqueLocal = Variable(name: "", isMutable: false, type: .bool, owner: currentFunction)
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)
        let node = Expr(.view(api: canvasViewAPI, arguments: [
            closureExpr,
            integerConstant(0, at: at),
            Expr(.variable(opaqueLocal), type: .bool, position: at),
        ]), type: .view, position: at)
        return Expr(.viewStatements([
            .declare(opaqueLocal, opaqueExpr),
            .assign(target: Expr(.variable(result), type: .view, position: at), value: node, position: at),
        ], result: result), type: .view, position: at)
    }

    private func resolveCanvasRenderer(_ node: ClosureExprSyntax, at: Int32) throws -> FunctionDecl {
        let names = try canvasRendererParameters(node, at: at)
        let function = FunctionDecl(name: "canvasRenderer", position: at)
        function.parent = currentFunction
        allFunctions.append(function)
        let contextVar = Variable(name: names.context ?? "_", isMutable: true, type: graphicsContextType, owner: function)
        let sizeVar = Variable(name: names.size ?? "_", isMutable: false, type: sizeType, owner: function)
        function.parameters = [
            Parameter(label: nil, variable: contextVar, defaultValue: nil),
            Parameter(label: nil, variable: sizeVar, defaultValue: nil),
        ]
        function.result = .void
        let outerFunction = currentFunction
        let outerScope = scope
        currentFunction = function
        scope = Scope(parent: outerScope)
        if let contextName = names.context {
            scope.variables[contextName] = contextVar
        }
        if let sizeName = names.size {
            scope.variables[sizeName] = sizeVar
        }
        function.body = statements(node.statements, isTopLevel: false)
        currentFunction = outerFunction
        scope = outerScope
        return function
    }

    private func canvasRendererParameters(_ node: ClosureExprSyntax, at: Int32) throws -> (context: String?, size: String?) {
        guard let signature = node.signature else {
            throw failure(.unsupportedSyntax, at: at, item: "Canvas renderer without named parameters", alternative: "write Canvas { context, size in ... }")
        }
        guard signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil else {
            throw failure(.unsupportedSyntax, at: position(of: signature), item: "Canvas renderer signature \(text(of: signature))", alternative: "write Canvas { context, size in ... }")
        }
        switch signature.parameterClause {
        case .simpleInput(let list)?:
            let params = Array(list)
            guard params.count == 2 else {
                throw failure(.wrongArguments, at: position(of: list), item: "Canvas renderer takes 2 parameters (context, size)", alternative: "write Canvas { context, size in ... }")
            }
            let first = params[0].name.tokenKind == .wildcard ? nil : params[0].name.text
            let second = params[1].name.tokenKind == .wildcard ? nil : params[1].name.text
            return (first, second)
        case .parameterClause(let clause)?:
            let params = Array(clause.parameters)
            guard params.count == 2 else {
                throw failure(.wrongArguments, at: position(of: clause), item: "Canvas renderer takes 2 parameters (context, size)", alternative: "write Canvas { context, size in ... }")
            }
            let first = params[0].firstName.tokenKind == .wildcard ? nil : params[0].firstName.text
            let second = params[1].firstName.tokenKind == .wildcard ? nil : params[1].firstName.text
            return (first, second)
        case nil:
            throw failure(.unsupportedSyntax, at: at, item: "Canvas renderer without parameters", alternative: "write Canvas { context, size in ... }")
        }
    }

    func graphicsContextMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard isGraphicsContext(base.type) else { return nil }
        let items = callArguments.items
        let labels = items.map(\.label)
        switch name {
        case "translateBy":
            guard labels == ["x", "y"] else {
                throw failure(.wrongArguments, at: at, item: "GraphicsContext.translateBy(\(labelList(callArguments)))", alternative: "write context.translateBy(x: dx, y: dy)")
            }
            try requireMutable(base, at: at, item: "translateBy on an immutable GraphicsContext")
            let x = try coerce(try expression(items[0].value, expected: .double), to: .double, syntax: items[0].value)
            let y = try coerce(try expression(items[1].value, expected: .double), to: .double, syntax: items[1].value)
            return library(.canvasTransform, [canvasTransformsField(of: base, at: at), integerConstant(1, at: at), x, y], .void, at: at)

        case "scaleBy":
            guard labels == ["x", "y"] else {
                throw failure(.wrongArguments, at: at, item: "GraphicsContext.scaleBy(\(labelList(callArguments)))", alternative: "write context.scaleBy(x: sx, y: sy)")
            }
            try requireMutable(base, at: at, item: "scaleBy on an immutable GraphicsContext")
            let x = try coerce(try expression(items[0].value, expected: .double), to: .double, syntax: items[0].value)
            let y = try coerce(try expression(items[1].value, expected: .double), to: .double, syntax: items[1].value)
            return library(.canvasTransform, [canvasTransformsField(of: base, at: at), integerConstant(2, at: at), x, y], .void, at: at)

        case "rotate":
            guard labels == ["by"] else {
                throw failure(.wrongArguments, at: at, item: "GraphicsContext.rotate(\(labelList(callArguments)))", alternative: "write context.rotate(by: .degrees(45)) or .radians(1.0)")
            }
            try requireMutable(base, at: at, item: "rotate on an immutable GraphicsContext")
            let angle = try angleOperands(items[0].value)
            let radians: Expr
            if case .integerLiteral(1, _) = angle.kind.kind {
                radians = angle.value
            } else {
                radians = Expr(.arithmetic(.multiply, angle.value, Expr(.floatLiteral(Double.pi / 180.0), type: .double, position: at)), type: .double, position: at)
            }
            return library(.canvasTransform, [canvasTransformsField(of: base, at: at), integerConstant(3, at: at), radians, Expr(.floatLiteral(0), type: .double, position: at)], .void, at: at)

        case "clip":
            guard labels == ["to"] else {
                throw failure(.wrongArguments, at: at, item: "GraphicsContext.clip(\(labelList(callArguments)))", alternative: "write context.clip(to: path)")
            }
            try requireMutable(base, at: at, item: "clip on an immutable GraphicsContext")
            let path = try coerce(try expression(items[0].value, expected: pathType), to: pathType, syntax: items[0].value)
            return library(.canvasClip, [canvasTransformsField(of: base, at: at), segments(of: path, at: at)], .void, at: at)

        case "fill":
            guard labels == [nil, "with"] || labels == [nil, "with", "style"] else {
                throw failure(.wrongArguments, at: at, item: "GraphicsContext.fill(\(labelList(callArguments)))", alternative: "write context.fill(path, with: .color(.blue))")
            }
            let path = try coerce(try expression(items[0].value, expected: pathType), to: pathType, syntax: items[0].value)
            let color = try canvasShadingColor(items[1].value)
            let (eoFill, antialiased) = try items.count == 3 ? canvasFillStyle(items[2].value, at: at) : (Expr(.boolLiteral(false), type: .bool, position: at), Expr(.boolLiteral(true), type: .bool, position: at))
            let locals = LoopLocals(resolver: self, at: at)
            let ctx = locals.variable("$ctx", graphicsContextType, mutable: false)
            let done = locals.variable("$done", .void, mutable: false)
            let draw = library(.canvasFill, [
                canvasTransformsField(of: locals.read(ctx), at: at),
                segments(of: path, at: at),
                color,
                canvasOpacityField(of: locals.read(ctx), at: at),
                eoFill,
                antialiased,
            ], .void, at: at)
            return Expr(.viewStatements([.declare(ctx, base), .declare(done, draw)], result: done), type: .void, position: at)

        case "stroke":
            guard labels == [nil, "with"] || labels == [nil, "with", "lineWidth"] || labels == [nil, "with", "style"] else {
                throw failure(.wrongArguments, at: at, item: "GraphicsContext.stroke(\(labelList(callArguments)))", alternative: "write context.stroke(path, with: .color(.blue), lineWidth: 2) or style: StrokeStyle(...)")
            }
            let path = try coerce(try expression(items[0].value, expected: pathType), to: pathType, syntax: items[0].value)
            let color = try canvasShadingColor(items[1].value)
            let locals = LoopLocals(resolver: self, at: at)
            let ctx = locals.variable("$ctx", graphicsContextType, mutable: false)
            let done = locals.variable("$done", .void, mutable: false)
            if labels == [nil, "with", "style"] {
                let style = try strokeStyleNode(items[2].value)
                let draw = library(.canvasStrokeStyle, [
                    canvasTransformsField(of: locals.read(ctx), at: at),
                    segments(of: path, at: at),
                    color,
                    style,
                    canvasOpacityField(of: locals.read(ctx), at: at),
                ], .void, at: at)
                return Expr(.viewStatements([.declare(ctx, base), .declare(done, draw)], result: done), type: .void, position: at)
            }
            let lineWidth: Expr
            if labels == [nil, "with", "lineWidth"] {
                lineWidth = try coerce(try expression(items[2].value, expected: .double), to: .double, syntax: items[2].value)
            } else {
                lineWidth = Expr(.floatLiteral(1), type: .double, position: at)
            }
            let draw = library(.canvasStroke, [
                canvasTransformsField(of: locals.read(ctx), at: at),
                segments(of: path, at: at),
                color,
                canvasOpacityField(of: locals.read(ctx), at: at),
                lineWidth,
            ], .void, at: at)
            return Expr(.viewStatements([.declare(ctx, base), .declare(done, draw)], result: done), type: .void, position: at)

        case "draw":
            guard labels == [nil, "at"] || labels == [nil, "at", "anchor"] else {
                throw failure(.wrongArguments, at: at, item: "GraphicsContext.draw(\(labelList(callArguments)))", alternative: "write context.draw(Text(\"Label\"), at: CGPoint(x: 10, y: 10), anchor: .center)")
            }
            let textExpr = try coerce(try expression(items[0].value, expected: .swiftUIValue(textValueType)), to: .swiftUIValue(textValueType), syntax: items[0].value)
            let point = try geometryArgument(items[1].value, type: pointType)
            let anchor = try items.count == 3 ? canvasUnitPoint(items[2].value) : (Expr(.floatLiteral(0.5), type: .double, position: at), Expr(.floatLiteral(0.5), type: .double, position: at))
            let locals = LoopLocals(resolver: self, at: at)
            let ctx = locals.variable("$ctx", graphicsContextType, mutable: false)
            let pt = locals.variable("$pt", pointType, mutable: false)
            let done = locals.variable("$done", .void, mutable: false)
            let draw = library(.canvasDrawText, [
                canvasTransformsField(of: locals.read(ctx), at: at),
                textExpr,
                canvasOpacityField(of: locals.read(ctx), at: at),
                Expr(.field(locals.read(pt), 0), type: .double, position: at),
                Expr(.field(locals.read(pt), 1), type: .double, position: at),
                anchor.0,
                anchor.1,
            ], .void, at: at)
            return Expr(.viewStatements([.declare(ctx, base), .declare(pt, point), .declare(done, draw)], result: done), type: .void, position: at)

        case "drawLayer":
            guard labels == [nil] || labels == ["content"], let closureSyntax = items[0].value.as(ClosureExprSyntax.self) else {
                throw failure(.wrongArguments, at: at, item: "GraphicsContext.drawLayer(\(labelList(callArguments)))", alternative: "write context.drawLayer { layer in ... }")
            }
            return try resolveCanvasDrawLayer(base: base, closure: closureSyntax, at: at)

        default:
            throw failure(.unsupportedMember, at: at, item: "GraphicsContext.\(name)", alternative: canvasAlternative)
        }
    }

    private func resolveCanvasDrawLayer(base: Expr, closure: ClosureExprSyntax, at: Int32) throws -> Expr {
        let paramName: String?
        if let signature = closure.signature {
            guard signature.attributes.isEmpty, signature.capture == nil, signature.effectSpecifiers == nil, signature.returnClause == nil else {
                throw failure(.unsupportedSyntax, at: position(of: signature), item: "drawLayer closure signature", alternative: "write context.drawLayer { layer in ... }")
            }
            switch signature.parameterClause {
            case .simpleInput(let list)?:
                let params = Array(list)
                guard params.count == 1 else {
                    throw failure(.wrongArguments, at: position(of: list), item: "drawLayer closure takes 1 parameter", alternative: "write context.drawLayer { layer in ... }")
                }
                paramName = params[0].name.tokenKind == .wildcard ? nil : params[0].name.text
            case .parameterClause(let clause)?:
                let params = Array(clause.parameters)
                guard params.count == 1 else {
                    throw failure(.wrongArguments, at: position(of: clause), item: "drawLayer closure takes 1 parameter", alternative: "write context.drawLayer { layer in ... }")
                }
                paramName = params[0].firstName.tokenKind == .wildcard ? nil : params[0].firstName.text
            case nil:
                paramName = nil
            }
        } else {
            paramName = nil
        }
        let layerVar = Variable(name: paramName ?? "$layer", isMutable: true, type: graphicsContextType, owner: currentFunction)
        let outerScope = scope
        scope = Scope(parent: outerScope)
        if let paramName {
            scope.variables[paramName] = layerVar
        }
        var body: [Stmt] = [.declare(layerVar, base)]
        body.append(contentsOf: statements(closure.statements, isTopLevel: false))
        let done = Variable(name: "$done", isMutable: false, type: .void, owner: currentFunction)
        scope = outerScope
        return Expr(.viewStatements(body, result: done), type: .void, position: at)
    }

    private func canvasOpacityField(of context: Expr, at: Int32) -> Expr {
        Expr(.field(context, 0), type: .double, position: at)
    }

    private func canvasTransformsField(of context: Expr, at: Int32) -> Expr {
        Expr(.field(context, 1), type: .array(.double), position: at)
    }

    private func canvasShadingColor(_ syntax: ExprSyntax) throws -> Expr {
        let at = position(of: syntax)
        guard let call = syntax.as(FunctionCallExprSyntax.self),
              let member = call.calledExpression.as(MemberAccessExprSyntax.self),
              member.declName.baseName.text == "color",
              member.base.map({ text(of: $0) == "GraphicsContext.Shading" }) ?? true,
              call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty,
              call.arguments.count == 1, let only = call.arguments.first, only.label == nil else {
            throw failure(.unsupportedMember, at: at, item: "GraphicsContext.Shading \(text(of: syntax))", alternative: "use .color(Color), as in .color(.blue) or .color(.red.opacity(0.5))")
        }
        return try coerce(try expression(only.expression, expected: .swiftUIValue("Color")), to: .swiftUIValue("Color"), syntax: only.expression)
    }

    private func canvasFillStyle(_ syntax: ExprSyntax, at: Int32) throws -> (eoFill: Expr, antialiased: Expr) {
        guard let call = syntax.as(FunctionCallExprSyntax.self),
              text(of: call.calledExpression) == "FillStyle",
              call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty else {
            throw failure(.unsupportedMember, at: position(of: syntax), item: "FillStyle \(text(of: syntax))", alternative: "write FillStyle(eoFill: false, antialiased: true)")
        }
        var eoFill = Expr(.boolLiteral(false), type: .bool, position: at)
        var antialiased = Expr(.boolLiteral(true), type: .bool, position: at)
        for argument in call.arguments {
            switch argument.label?.text {
            case "eoFill":
                eoFill = try coerce(try expression(argument.expression, expected: .bool), to: .bool, syntax: argument.expression)
            case "antialiased":
                antialiased = try coerce(try expression(argument.expression, expected: .bool), to: .bool, syntax: argument.expression)
            default:
                throw failure(.unsupportedMember, at: position(of: argument), item: "FillStyle argument \(argument.label?.text ?? "_")", alternative: "write FillStyle(eoFill: false, antialiased: true)")
            }
        }
        return (eoFill, antialiased)
    }

    private func canvasUnitPoint(_ syntax: ExprSyntax) throws -> (Expr, Expr) {
        let at = position(of: syntax)
        if let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
           member.base.map({ text(of: $0) == "UnitPoint" }) ?? true,
           let coords = staticUnitPoints[member.declName.baseName.text] {
            return (Expr(.floatLiteral(coords.0), type: .double, position: at), Expr(.floatLiteral(coords.1), type: .double, position: at))
        }
        if let call = syntax.as(FunctionCallExprSyntax.self),
           text(of: call.calledExpression) == "UnitPoint",
           call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty,
           call.arguments.count == 2 {
            let args = Array(call.arguments)
            if args[0].label?.text == "x", args[1].label?.text == "y" {
                let x = try coerce(try expression(args[0].expression, expected: .double), to: .double, syntax: args[0].expression)
                let y = try coerce(try expression(args[1].expression, expected: .double), to: .double, syntax: args[1].expression)
                return (x, y)
            }
        }
        throw failure(.unsupportedMember, at: at, item: "UnitPoint \(text(of: syntax))", alternative: "write .center, .topLeading, .bottomTrailing, or UnitPoint(x: 0.5, y: 0.5)")
    }

    func makeCanvasInvoker() -> FunctionDecl? {
        guard !canvasClosures.isEmpty else { return nil }
        let function = FunctionDecl(name: "invokeCanvas", position: 0)
        let closureType = TypeRef.function(parameters: [graphicsContextType, sizeType], result: .void)
        let closure = Variable(name: "renderer", isMutable: false, type: closureType, owner: function)
        let width = Variable(name: "width", isMutable: false, type: .double, owner: function)
        let height = Variable(name: "height", isMutable: false, type: .double, owner: function)
        function.parameters = [
            Parameter(label: nil, variable: closure, defaultValue: nil),
            Parameter(label: nil, variable: width, defaultValue: nil),
            Parameter(label: nil, variable: height, defaultValue: nil),
        ]
        function.result = .void
        let context = Expr(
            .structInit(graphicsContextStruct, [Expr(.floatLiteral(1), type: .double, position: 0), Expr(.arrayLiteral([]), type: .array(.double), position: 0)]),
            type: graphicsContextType,
            position: 0
        )
        let size = Expr(
            .structInit(geometry.size, [Expr(.variable(width), type: .double, position: 0), Expr(.variable(height), type: .double, position: 0)]),
            type: sizeType,
            position: 0
        )
        let call = Expr(.closureCall(Expr(.variable(closure), type: closureType, position: 0), [context, size]), type: .void, position: 0)
        function.body = [.expression(call)]
        allFunctions.append(function)
        return function
    }

    func checkCanvasClosures() {
        for (closure, _) in canvasClosures {
            var visited: Set<ObjectIdentifier> = []
            if let problem = canvasImpurity(of: closure, visited: &visited) {
                report(
                    .unsupportedSyntax,
                    at: problem.position,
                    item: "\(problem.item) in Canvas, which SwiftUI calls during drawing as often as it likes",
                    alternative: "compute the drawing from read-only values and size only"
                )
            }
        }
    }

    private func canvasImpurity(of function: FunctionDecl, visited: inout Set<ObjectIdentifier>) -> (item: String, position: Int32)? {
        guard visited.insert(ObjectIdentifier(function)).inserted else { return nil }
        if function.isAsync {
            return ("a call to the async function \(function.name)", function.position)
        }
        for statement in function.body {
            if let problem = canvasImpurity(ofStatement: statement, visited: &visited) { return problem }
        }
        return nil
    }

    private func canvasImpurity(ofStatement statement: Stmt, visited: inout Set<ObjectIdentifier>) -> (item: String, position: Int32)? {
        switch statement {
        case .assign(let target, let value, let pos), .compoundAssign(_, let target, let value, let pos), .delegateInitialization(let target, let value, let pos):
            if targetTouchesSharedState(target) {
                return ("mutating state", pos)
            }
            if let problem = canvasImpurity(of: target, visited: &visited) { return problem }
            return canvasImpurity(of: value, visited: &visited)
        case .expression(let expr), .declare(_, let expr):
            return canvasImpurity(of: expr, visited: &visited)
        case .returnValue(let expr?, _):
            return canvasImpurity(of: expr, visited: &visited)
        case .ifElse(let conditions, let thenBody, let otherwiseBody):
            if let problem = canvasImpurity(ofConditions: conditions, visited: &visited) { return problem }
            for inner in thenBody + otherwiseBody {
                if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
            }
            return nil
        case .guardElse(let conditions, let otherwiseBody):
            if let problem = canvasImpurity(ofConditions: conditions, visited: &visited) { return problem }
            for inner in otherwiseBody {
                if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
            }
            return nil
        case .whileLoop(let conditions, let body, _):
            if let problem = canvasImpurity(ofConditions: conditions, visited: &visited) { return problem }
            for inner in body {
                if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
            }
            return nil
        case .repeatWhile(let body, let condition, _):
            for inner in body {
                if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
            }
            return canvasImpurity(of: condition, visited: &visited)
        case .forRange(_, let lower, let upper, _, let body, _, _):
            if let problem = canvasImpurity(of: lower, visited: &visited) { return problem }
            if let problem = canvasImpurity(of: upper, visited: &visited) { return problem }
            for inner in body {
                if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
            }
            return nil
        case .forArray(_, let array, let body, _):
            if let problem = canvasImpurity(of: array, visited: &visited) { return problem }
            for inner in body {
                if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
            }
            return nil
        case .switchOver(let subject, let cases, _):
            if let problem = canvasImpurity(of: subject, visited: &visited) { return problem }
            for item in cases {
                if let guardExpr = item.guardCondition, let problem = canvasImpurity(of: guardExpr, visited: &visited) { return problem }
                for inner in item.body {
                    if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
                }
            }
            return nil
        case .block(let body):
            for inner in body {
                if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
            }
            return nil
        case .localFunction(_, let fn):
            return canvasImpurity(of: fn, visited: &visited)
        case .optionalChained(let base, _, let body):
            if let problem = canvasImpurity(of: base, visited: &visited) { return problem }
            for inner in body {
                if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
            }
            return nil
        case .throwError(let inner):
            return canvasImpurity(ofStatement: inner, visited: &visited)
        case .doCatch(let body, let dispatch):
            for inner in body + dispatch {
                if let problem = canvasImpurity(ofStatement: inner, visited: &visited) { return problem }
            }
            return nil
        case .breakTo, .continueTo, .returnValue(nil, _):
            return nil
        }
    }

    private func canvasImpurity(ofConditions conditions: [Condition], visited: inout Set<ObjectIdentifier>) -> (item: String, position: Int32)? {
        for condition in conditions {
            switch condition {
            case .boolean(let expr), .optionalBinding(_, let expr), .pattern(_, let expr):
                if let problem = canvasImpurity(of: expr, visited: &visited) { return problem }
            }
        }
        return nil
    }

    private func targetTouchesSharedState(_ target: Expr) -> Bool {
        switch target.kind {
        case .stateValue, .bindingValue:
            return true
        case .variable(let variable):
            return (variable.isGlobal || variable.isFileScope) && variable.isMutable && !lazyStaticCells.contains(ObjectIdentifier(variable))
        case .field(let base, _):
            if case .structure(let structure) = solver.shallow(base.type), structure.isClass {
                return true
            }
            return targetTouchesSharedState(base)
        case .subscriptGet(let base, _):
            return targetTouchesSharedState(base)
        default:
            return false
        }
    }

    private func canvasImpurity(of expression: Expr, visited: inout Set<ObjectIdentifier>) -> (item: String, position: Int32)? {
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
        case .viewScope, .keyedViewScope, .forEachViews, .lazyForEachViews, .lazyRow:
            return ("building views", expression.position)
        case .viewStatements(let stmts, _):
            for stmt in stmts {
                if let problem = canvasImpurity(ofStatement: stmt, visited: &visited) { return problem }
            }
            return nil
        case .mutatingCall(let function, let target, _):
            if targetTouchesSharedState(target) {
                return ("mutating state", expression.position)
            }
            if let problem = canvasImpurity(of: function, visited: &visited) { return problem }
        case .call(let function, _), .localCall(_, let function, _), .closure(let function), .functionReference(let function):
            if let problem = canvasImpurity(of: function, visited: &visited) { return problem }
        case .field:
            for observer in observerFunctions(reachedBy: expression) {
                if let problem = canvasImpurity(of: observer, visited: &visited) { return problem }
            }
        case .defaultArgument(let value):
            if let problem = canvasImpurity(of: value, visited: &visited) { return problem }
        case .fieldDefault(let field):
            if let value = field.defaultValue, let problem = canvasImpurity(of: value, visited: &visited) { return problem }
        default:
            break
        }
        for child in expression.children {
            if let problem = canvasImpurity(of: child, visited: &visited) { return problem }
        }
        return nil
    }
}
