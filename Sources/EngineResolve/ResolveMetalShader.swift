import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

private let metalShaderAlternative = "write MetalShaderView(fragment: \"...\", time: t, touch: point, parameters: [a, b])"

extension Resolver {
    func isCapabilityViewName(_ name: String) -> Bool {
        importsCapabilities && name == "MetalShaderView"
    }

    func metalShaderView(_ call: FunctionCallExprSyntax, at: Int32) throws -> Expr {
        guard importsCapabilities else {
            throw failure(
                .unsupportedMember,
                at: at,
                item: "MetalShaderView without import Capabilities",
                alternative: "add 'import Capabilities' at the top of the file"
            )
        }
        if let trailing = call.trailingClosure {
            throw failure(.unsupportedSyntax, at: position(of: trailing), item: "trailing closure on MetalShaderView", alternative: metalShaderAlternative)
        }
        if let extra = call.additionalTrailingClosures.first {
            throw failure(.unsupportedSyntax, at: position(of: extra), item: "trailing closure \(extra.label.text): on MetalShaderView", alternative: metalShaderAlternative)
        }

        var fragmentSyntax: ExprSyntax?
        var timeSyntax: ExprSyntax?
        var touchSyntax: ExprSyntax?
        var parametersSyntax: ExprSyntax?
        var lastOrdinal = -1

        for argument in call.arguments {
            let label = argument.label?.text
            let argPos = position(of: argument)
            let ordinal: Int
            switch label {
            case "fragment":
                guard fragmentSyntax == nil else {
                    throw failure(.wrongArguments, at: argPos, item: "duplicate fragment: argument on MetalShaderView", alternative: metalShaderAlternative)
                }
                ordinal = 0
                fragmentSyntax = argument.expression
            case "time":
                guard timeSyntax == nil else {
                    throw failure(.wrongArguments, at: argPos, item: "duplicate time: argument on MetalShaderView", alternative: metalShaderAlternative)
                }
                ordinal = 1
                timeSyntax = argument.expression
            case "touch":
                guard touchSyntax == nil else {
                    throw failure(.wrongArguments, at: argPos, item: "duplicate touch: argument on MetalShaderView", alternative: metalShaderAlternative)
                }
                ordinal = 2
                touchSyntax = argument.expression
            case "parameters":
                guard parametersSyntax == nil else {
                    throw failure(.wrongArguments, at: argPos, item: "duplicate parameters: argument on MetalShaderView", alternative: metalShaderAlternative)
                }
                ordinal = 3
                parametersSyntax = argument.expression
            default:
                throw failure(.unsupportedMember, at: argPos, item: "MetalShaderView argument \(label ?? "_")", alternative: metalShaderAlternative)
            }
            if ordinal <= lastOrdinal {
                throw failure(.wrongArguments, at: argPos, item: "argument \(label ?? "_"): out of order on MetalShaderView", alternative: metalShaderAlternative)
            }
            lastOrdinal = ordinal
        }

        guard let fragmentSyntax else {
            throw failure(.wrongArguments, at: at, item: "MetalShaderView requires a fragment: argument", alternative: metalShaderAlternative)
        }

        let fragmentExpr = try coerce(try expression(fragmentSyntax, expected: .string), to: .string, syntax: fragmentSyntax)
        let fragmentPos = position(of: fragmentSyntax)
        if case .stringLiteral(let literalSource) = fragmentExpr.kind {
            if case .failure(let error) = MetalShaderValidator.validate(literalSource) {
                throw failure(.unsupportedSyntax, at: fragmentPos, item: error.item, alternative: error.alternative)
            }
        }

        let timeExpr: Expr
        if let timeSyntax {
            timeExpr = try drawingNumber(timeSyntax)
        } else {
            timeExpr = Expr(.floatLiteral(0), type: .double, position: at)
        }

        let pointType = TypeRef.structure(geometry.point)
        let resolvedTouch: (expr: Expr, pos: Int32)?
        if let touchSyntax {
            let touchPos = position(of: touchSyntax)
            let expr = try coerce(try expression(touchSyntax, expected: pointType), to: pointType, syntax: touchSyntax)
            resolvedTouch = (expr, touchPos)
        } else {
            resolvedTouch = nil
        }

        let parametersExpr: Expr
        if let parametersSyntax {
            let arrayType = TypeRef.array(.double)
            let resolved = try coerce(try expression(parametersSyntax, expected: arrayType), to: arrayType, syntax: parametersSyntax)
            if case .arrayLiteral(let elements) = resolved.kind {
                if elements.count > maximumMetalShaderParameters {
                    throw failure(
                        .wrongArguments,
                        at: position(of: parametersSyntax),
                        item: "MetalShaderView accepts at most \(maximumMetalShaderParameters) parameters",
                        alternative: "pass at most \(maximumMetalShaderParameters) Double values in parameters:"
                    )
                }
                for element in elements {
                    if let number = literalNumber(element), !(abs(number) <= maximumViewNumber) {
                        throw failure(.wrongArguments, at: element.position, item: "view number \(number) is beyond the limit of 1e9")
                    }
                }
            }
            parametersExpr = resolved
        } else {
            parametersExpr = Expr(.arrayLiteral([]), type: .array(.double), position: at)
        }

        let fragmentLocal = Variable(name: "", isMutable: false, type: .string, owner: currentFunction)
        let timeLocal = Variable(name: "", isMutable: false, type: .double, owner: currentFunction)
        let paramsLocal = Variable(name: "", isMutable: false, type: .array(.double), owner: currentFunction)
        let result = Variable(name: "", isMutable: true, type: .view, owner: currentFunction)

        if let resolvedTouch {
            let touchLocal = Variable(name: "", isMutable: false, type: pointType, owner: currentFunction)
            let touchRef = Expr(.variable(touchLocal), type: pointType, position: resolvedTouch.pos)
            let touchX = Expr(.field(touchRef, 0), type: .double, position: resolvedTouch.pos)
            let touchY = Expr(.field(touchRef, 1), type: .double, position: resolvedTouch.pos)
            let viewNode = Expr(
                .view(api: metalShaderViewAPI, arguments: [
                    Expr(.variable(fragmentLocal), type: .string, position: at),
                    Expr(.variable(timeLocal), type: .double, position: at),
                    touchX,
                    touchY,
                    Expr(.variable(paramsLocal), type: .array(.double), position: at),
                ]),
                type: .view,
                position: at
            )
            return Expr(.viewStatements([
                .declare(fragmentLocal, fragmentExpr),
                .declare(timeLocal, timeExpr),
                .declare(touchLocal, resolvedTouch.expr),
                .declare(paramsLocal, parametersExpr),
                .assign(target: Expr(.variable(result), type: .view, position: at), value: viewNode, position: at),
            ], result: result), type: .view, position: at)
        } else {
            let zero = Expr(.floatLiteral(0), type: .double, position: at)
            let viewNode = Expr(
                .view(api: metalShaderViewAPI, arguments: [
                    Expr(.variable(fragmentLocal), type: .string, position: at),
                    Expr(.variable(timeLocal), type: .double, position: at),
                    zero,
                    zero,
                    Expr(.variable(paramsLocal), type: .array(.double), position: at),
                ]),
                type: .view,
                position: at
            )
            return Expr(.viewStatements([
                .declare(fragmentLocal, fragmentExpr),
                .declare(timeLocal, timeExpr),
                .declare(paramsLocal, parametersExpr),
                .assign(target: Expr(.variable(result), type: .view, position: at), value: viewNode, position: at),
            ], result: result), type: .view, position: at)
        }
    }
}
