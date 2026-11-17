import EngineBytecode
import EngineDiagnostics
import EngineIR

private let sliderStepAlternative = "give a step above zero and at most the range, which it divides into at most \(Int(maximumSliderSteps)) steps, as in Slider(value: $value, in: 5...30, step: 1)"
private let rangeAPI = -10

extension Resolver {
    func checkedSliderStep(_ api: ViewAPI, arguments: [Expr?], receiverCount: Int, at: Int32) throws -> [Expr?] {
        guard api.owner == "Slider", api.name == "init",
              let stepIndex = api.parameters.firstIndex(where: { $0.label == "step" }),
              let step = arguments[stepIndex + receiverCount] else { return arguments }
        guard let rangeIndex = api.parameters.firstIndex(where: { $0.label == "in" }), let range = arguments[rangeIndex + receiverCount] else {
            throw failure(.unsupportedSyntax, at: step.position, item: "Slider step without a range", alternative: sliderStepAlternative)
        }
        guard case .view(rangeAPI, let bounds) = range.kind, bounds.count == 2, let lower = bounds[0], let upper = bounds[1] else {
            throw failure(.unsupportedSyntax, at: range.position, item: "Slider step with a range that is not written as lower...upper", alternative: sliderStepAlternative)
        }
        if let low = literalNumber(lower), let high = literalNumber(upper), let size = literalNumber(step) {
            guard isSafeSliderStep(lower: low, upper: high, step: size) else {
                throw failure(.wrongArguments, at: step.position, item: "Slider step \(size) over \(low)...\(high)", alternative: sliderStepAlternative)
            }
            return arguments
        }
        guard isRepeatableRead(lower), isRepeatableRead(upper) else {
            throw failure(.unsupportedSyntax, at: range.position, item: "Slider step with a range bound computed by a call", alternative: "store the bounds in properties or constants first")
        }
        var checked = arguments
        checked[stepIndex + receiverCount] = library(.checkSliderStep, [lower, upper, step], step.type, at: step.position)
        return checked
    }

    private func isRepeatableRead(_ expression: Expr) -> Bool {
        switch expression.kind {
        case .integerLiteral, .floatLiteral, .variable:
            return true
        case .negate(let operand), .field(let operand, _), .stateValue(let operand), .bindingValue(let operand):
            return isRepeatableRead(operand)
        default:
            return false
        }
    }
}
