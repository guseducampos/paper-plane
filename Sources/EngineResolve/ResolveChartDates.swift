import EngineBytecode
import EngineDiagnostics
import EngineIR
import SwiftSyntax

let datePlottableAPI = datePlottableViewAPI
private let chartDateUnitAlternative = "write unit: as one of \(chartDateUnitNames.map { ".\($0)" }.joined(separator: ", "))"

extension Resolver {
    func plottableShape(_ call: FunctionCallExprSyntax) -> ViewCallValue? {
        let arguments = Array(call.arguments)
        guard call.trailingClosure == nil, call.additionalTrailingClosures.isEmpty, (2...4).contains(arguments.count),
              arguments[0].label == nil, arguments[1].label == nil else {
            return nil
        }
        let trailingLabels = arguments.dropFirst(2).map { $0.label?.text }
        guard trailingLabels == Array(["unit", "calendar"].prefix(trailingLabels.count)) else { return nil }
        return .plottable(
            label: arguments[0].expression,
            value: arguments[1].expression,
            unit: arguments.count > 2 ? arguments[2].expression : nil,
            calendar: arguments.count > 3 ? arguments[3].expression : nil
        )
    }

    func chartDateUnitIndex(_ syntax: ExprSyntax) throws -> Int {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.declName.argumentNames == nil,
              member.base.map({ text(of: $0) == "Calendar.Component" && lookup("Calendar") == nil && structNamed("Calendar") == nil }) ?? true else {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "chart date unit \(text(of: syntax))", alternative: chartDateUnitAlternative)
        }
        let name = member.declName.baseName.text
        guard let index = chartDateUnitNames.firstIndex(of: name) else {
            throw failure(.unsupportedMember, at: position(of: syntax), item: "chart date unit .\(name)", alternative: chartDateUnitAlternative)
        }
        return index
    }
}
