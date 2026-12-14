import Foundation
import EngineDiagnostics
import EngineIR
import SwiftSyntax

extension Resolver {
    func classify(
        _ syntax: ExprSyntax,
        hasLocalizedOverload: Bool,
        takesRange: Bool,
        takesView: Bool = false,
        takesColors: Bool = false,
        convertsSubstring: Bool? = nil
    ) throws -> ViewCallValue {
        if let literal = syntax.as(StringLiteralExprSyntax.self) {
            if literal.segments.contains(where: { $0.as(ExpressionSegmentSyntax.self) != nil }) {
                return .interpolatedLiteral
            }
            return .stringLiteral
        }
        let number = negatedOperand(of: syntax) ?? syntax
        if number.is(IntegerLiteralExprSyntax.self) { return .integerLiteral }
        if number.is(FloatLiteralExprSyntax.self) { return .floatLiteral }
        if syntax.is(BooleanLiteralExprSyntax.self) { return .booleanLiteral }
        if syntax.is(NilLiteralExprSyntax.self) { return .unbridged }
        if let call = syntax.as(FunctionCallExprSyntax.self), let callee = call.calledExpression.as(MemberAccessExprSyntax.self),
           callee.base == nil {
            if callee.declName.baseName.text == "constant", callee.declName.argumentNames == nil {
                return .constantBinding(syntax)
            }
            if callee.declName.baseName.text == "value", callee.declName.argumentNames == nil, let plottable = plottableShape(call) {
                return plottable
            }
            if staticShapeName(syntax) != nil { return .shapeExpression(syntax) }
            return isValueExpressionShape(syntax) ? .valueExpression(syntax) : .unbridged
        }
        if let closure = syntax.as(ClosureExprSyntax.self) { return .closure(closure) }
        if let tuple = syntax.as(TupleExprSyntax.self), tuple.elements.count == axisLabels.count { return .axisTuple(tuple) }
        if takesColors, syntax.is(ArrayExprSyntax.self) { return .arrayLiteral(syntax) }
        if isColorGradient(syntax) || isHierarchicalStyle(syntax) { return .valueExpression(syntax) }
        if let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base, let owner = libraryExtensionStaticOwner(base),
           let read = try staticPropertyRead(member.declName.baseName.text, of: owner, at: position(of: member.declName)) {
            return .resolved(read)
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), isInfinity(member) { return .unboundedNumber }
        if let member = syntax.as(MemberAccessExprSyntax.self), let value = valueMember(member) { return value }
        if let choice = try valueChoice(syntax) { return choice }
        if isShapeExpression(syntax) { return .shapeExpression(syntax) }
        if isValueExpressionShape(syntax) { return .valueExpression(syntax) }
        if takesView, isViewArgumentShape(syntax) { return .viewExpression(syntax) }
        if takesRange, let range = try closedRangeSyntax(syntax) { return .closedRange(range) }
        if let sequence = syntax.as(SequenceExprSyntax.self), case .binary(let name, _, _, let operatorAt) = try fold(sequence), name == "..." || name == "..<" {
            throw failure(.unsupportedType, at: operatorAt, item: "range value as a view argument", alternative: "use a range only where the view takes one, such as Slider(value:in:)")
        }
        if hasLocalizedOverload, try isStringLiteralChoice(syntax) {
            return .stringLiteralChoice(syntax)
        }
        if hasLocalizedOverload, let key = try localizedKeyChoice(syntax) {
            return .resolved(key)
        }
        if hasLocalizedOverload, let literal = transformClosureLiteral(in: syntax) {
            throw failure(
                .unsupportedSyntax,
                at: position(of: literal),
                item: "string literal \(text(of: literal)) returned from a closure whose result goes to the view argument, which Swift may type as a LocalizedStringKey",
                alternative: "unwrap first, as in if let value { Text(\"Latest \\(value)\") } else { Text(\"None\") }, build the text first with let text: String = ..., or declare the closure's result, as in { value -> String in ... }"
            )
        }
        if hasLocalizedOverload, let literal = contextualStringLiteral(in: syntax) {
            throw failure(
                .unsupportedSyntax,
                at: position(of: literal),
                item: "string literal \(text(of: literal)) whose type comes from the view argument",
                alternative: "pass a string literal, a ternary of string literals or a String value"
            )
        }
        let value = try expression(syntax)
        if solver.shallow(value.type) == .substring {
            guard convertsSubstring ?? hasLocalizedOverload else {
                throw failure(.unsupportedType, at: position(of: syntax), item: "Substring \(text(of: syntax)) where the view takes a String", alternative: "wrap it in String(...)")
            }
            return .resolved(Expr(.builtin(.stringConversion, [value]), type: .string, position: value.position))
        }
        return .resolved(value)
    }

    func valueMember(_ member: MemberAccessExprSyntax) -> ViewCallValue? {
        let name = member.declName.baseName.text
        guard member.declName.argumentNames == nil else { return .unbridged }
        guard let base = member.base else { return .valueMember(base: nil, name: name) }
        let baseName = text(of: base)
        if baseName == "Bundle", name == "module", isUnshadowedTypeName(baseName) {
            return .valueMember(base: baseName, name: name)
        }
        let root = baseName.split(separator: ".").first.map(String.init) ?? baseName
        guard swiftUIValues[baseName] != nil, !isShapeStyle(baseName), structNamed(root) == nil, enumNamed(root) == nil,
              visibleGlobalFunctions(root) == nil, lookup(root) == nil else {
            return nil
        }
        return .valueMember(base: baseName, name: name)
    }

    func probeRange(_ syntax: SequenceExprSyntax, of type: TypeRef) -> Bool {
        probes { try closedRangeNode(syntax, of: type) }
    }

    private func closedRangeSyntax(_ syntax: ExprSyntax) throws -> SequenceExprSyntax? {
        guard let sequence = syntax.as(SequenceExprSyntax.self) ?? parenthesizedSequence(syntax),
              case .binary(let name, _, _, _) = try fold(sequence) else {
            return nil
        }
        if name == "..<" {
            throw failure(
                .unsupportedSyntax,
                at: position(of: syntax),
                item: "half-open range \(text(of: syntax)) as a view argument",
                alternative: "write a closed range, such as 0...1"
            )
        }
        return name == "..." ? sequence : nil
    }

    func closedRangeNode(_ syntax: SequenceExprSyntax, of type: TypeRef) throws -> Expr {
        let at = position(of: syntax)
        guard case .binary("...", let left, let right, _) = try fold(syntax) else {
            throw failure(.unsupportedSyntax, at: at, item: "range \(text(of: syntax))")
        }
        let bounds = try [left, right].map { bound in
            let position = bound.position(using: self)
            let value = try coerceResolved(try resolveFolded(bound, expected: type), to: type, at: position)
            if !isProbingValues, let number = literalNumber(value), !(abs(number) <= maximumViewNumber) {
                throw failure(.wrongArguments, at: position, item: "view number \(number) is beyond the limit of 1e9")
            }
            return value
        }
        return Expr(.view(api: closedRangeAPI, arguments: bounds), type: .view, position: at)
    }

    private func isInfinity(_ member: MemberAccessExprSyntax) -> Bool {
        guard member.declName.baseName.text == "infinity", member.declName.argumentNames == nil else { return false }
        guard let base = member.base else { return true }
        let name = text(of: base)
        return (name == "CGFloat" || name == "Double") && lookup(name) == nil && structNamed(name) == nil
            && enumNamed(name) == nil && visibleGlobalFunctions(name) == nil
    }

    func valueChoice(_ syntax: ExprSyntax) throws -> ViewCallValue? {
        if let tuple = syntax.as(TupleExprSyntax.self), tuple.elements.count == 1, let only = tuple.elements.first, only.label == nil {
            return try valueChoice(only.expression)
        }
        guard let sequence = syntax.as(SequenceExprSyntax.self),
              sequence.elements.contains(where: { $0.is(UnresolvedTernaryExprSyntax.self) }),
              case .ternary(let condition, let then, let otherwise) = try fold(sequence) else {
            return nil
        }
        return try valueChoice(condition: condition, then: .leaf(then), otherwise: otherwise)
    }

    func valueChoice(condition: FoldedExpr, then: FoldedExpr, otherwise: FoldedExpr) throws -> ViewCallValue? {
        guard let first = try choiceBranch(then), let second = try choiceBranch(otherwise) else { return nil }
        return .valueChoice(condition: condition, first, second)
    }

    private func choiceBranch(_ branch: FoldedExpr) throws -> ViewCallValue? {
        switch branch {
        case .leaf(let syntax):
            var inner = syntax
            while let tuple = inner.as(TupleExprSyntax.self), tuple.elements.count == 1, let only = tuple.elements.first, only.label == nil {
                inner = only.expression
            }
            if let member = inner.as(MemberAccessExprSyntax.self), let value = valueMember(member), case .valueMember = value {
                return value
            }
            return try valueChoice(inner)
        case .ternary(let condition, let then, let otherwise):
            return try valueChoice(condition: condition, then: .leaf(then), otherwise: otherwise)
        default:
            return nil
        }
    }

    private func negatedOperand(of syntax: ExprSyntax) -> ExprSyntax? {
        guard let prefix = syntax.as(PrefixOperatorExprSyntax.self), prefix.operator.text == "-" else { return nil }
        return prefix.expression
    }

    func isPlainStringValue(_ value: ExprSyntax) -> Bool {
        if isProjectedBinding(value) { return true }
        if let call = value.as(FunctionCallExprSyntax.self) {
            return call.calledExpression.is(DeclReferenceExprSyntax.self) || call.calledExpression.is(MemberAccessExprSyntax.self)
        }
        return value.is(DeclReferenceExprSyntax.self) || value.is(MemberAccessExprSyntax.self)
    }

    private func isProjectedBinding(_ value: ExprSyntax) -> Bool {
        guard value.is(SubscriptCallExprSyntax.self) else { return false }
        var root = value
        while let next = spineChild(of: root) {
            root = next
        }
        return root.as(DeclReferenceExprSyntax.self)?.baseName.text.hasPrefix("$") == true
    }

    func viewArgument(_ argument: ViewCallArgument, parameter: ViewAPIParameter, at: Int32) throws -> Expr {
        if parameter.isResourceBundle {
            return try moduleBundleArgument(at: position(of: argument.syntax))
        }
        let kind = parameter.kind
        if kind == .viewValue {
            return try viewValueArgument(argument, at: at)
        }
        if kind == .localizedKey || kind == .localizedResource, let literal = withoutParentheses(argument.syntax).as(StringLiteralExprSyntax.self) {
            try rejectMarkdownLinkOnIOS(literal, at: position(of: argument.syntax))
        }
        switch argument.value {
        case .unboundedNumber:
            return Expr(.view(api: unboundedNumberAPI, arguments: []), type: .view, position: at)
        case .shapeExpression(let syntax):
            return try shapeArgument(syntax, insettable: kind == .insettableShape, at: at)
        case .valueMember(nil, _) where kind == .shape || kind == .insettableShape:
            return try shapeArgument(argument.syntax, insettable: kind == .insettableShape, at: at)
        case .valueExpression(let syntax):
            if takesStyleValues(parameter), !probeValueExpression(syntax, parameter: parameter), probeStyleExpression(syntax) || isStyleRooted(syntax) {
                return try styleExpressionNode(syntax)
            }
            guard let rule = computedValueRule(parameter) else {
                throw failure(.unsupportedMember, at: at, item: "computed value \(text(of: syntax))")
            }
            if rule.type == "Color", !takesStyleValues(parameter), isStyleRooted(syntax) {
                throw failure(.unsupportedMember, at: at, item: "style \(text(of: syntax)) where only a Color is taken", alternative: "pass a Color, such as Color.blue")
            }
            return try valueExpressionNode(syntax, type: rule.type, root: rule.root)
        case .arrayLiteral(let syntax) where kind == .value:
            guard let type = parameter.valueType, let array = syntax.as(ArrayExprSyntax.self) else {
                throw failure(.unsupportedMember, at: at, item: "value \(text(of: syntax))")
            }
            return try optionSetNode(array, type: type)
        case .arrayLiteral(let syntax):
            guard let type = parameter.valueType else {
                throw failure(.unsupportedMember, at: at, item: "array \(text(of: syntax))")
            }
            let values = TypeRef.array(.swiftUIValue(type))
            return try coerce(try expression(syntax, expected: values), to: values, syntax: syntax)
        case .valueMember(nil, let name) where kind == .styleValue:
            guard let index = valueIndex(parameter, base: nil, name: unbackticked(name)) else {
                throw failure(.unsupportedMember, at: at, item: "style \(name)")
            }
            try requireAvailableValue(unbackticked(name), of: parameter.valueType, at: at)
            return Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        case .valueMember, .valueChoice:
            return try valueIndexExpression(try commonStyle(argument.value, parameter: parameter, at: at), parameter: parameter, at: at)
        case .closure where kind == .action:
            markActionClosure(argument.syntax)
            return try escapingArgument(argument.syntax, expected: .function(parameters: [], result: .void))
        case .interpolatedLiteral where kind == .localizedKey:
            return try interpolatedKey(argument.syntax, at: at)
        case .interpolatedLiteral where kind == .localizedResource:
            let key = try interpolatedKey(argument.syntax, at: at)
            try requireResourceParts(key, at: at)
            return key
        case .closure(let closure):
            let wasBuildingChart = isBuildingChart
            isBuildingChart = kind == .chartBuilder
            defer { isBuildingChart = wasBuildingChart }
            return childrenList(try viewBuilderChildren(closure.statements), at: at)
        case .stringLiteralChoice(let syntax):
            return try stringLiteralChoiceArgument(syntax, kind: kind, at: at)
        case .plottable(let label, let value, let unit, let calendar):
            return try plottableArgument(label: label, value: value, unit: unit, calendar: calendar, at: at)
        case .closedRange(let syntax):
            return try closedRangeNode(syntax, of: kind == .intRange ? .int : .double)
        case .axisTuple(let tuple) where kind == .axis:
            return try axisNode(tuple, at: at)
        case .axisTuple(let tuple):
            throw failure(.unsupportedType, at: position(of: tuple), item: "tuple \(text(of: tuple)) as a view argument", alternative: "pass a tuple only to rotation3DEffect's axis:")
        case .constantBinding(let syntax):
            guard let wrapped = boundValueType(kind) else {
                throw failure(.unsupportedMember, at: at, item: "binding \(text(of: syntax)) for a parameter that takes no binding")
            }
            let binding = try expression(syntax, expected: .stateBox(wrapped))
            if !isProbingValues, case .constantBinding(let value) = binding.kind, let number = literalNumber(value), !(abs(number) <= maximumViewNumber) {
                throw failure(.wrongArguments, at: at, item: "view number \(text(of: syntax)) is beyond the limit of 1e9")
            }
            return binding
        case .resolved(let value) where solver.isLiteralVariable(value.type) && (kind == .double || kind == .cgFloat || kind == .int):
            return try coerceResolved(value, to: scalarType(kind), at: at)
        case .resolved(let value):
            return value
        default:
            let type = scalarType(kind)
            let value = try coerce(try expression(argument.syntax, expected: type), to: type, syntax: argument.syntax)
            if !isProbingValues, type == .double || type == .int, let number = literalNumber(value), !(abs(number) <= maximumViewNumber) {
                throw failure(.wrongArguments, at: at, item: "view number \(text(of: argument.syntax)) is beyond the limit of 1e9")
            }
            return value
        }
    }

    private func axisNode(_ tuple: TupleExprSyntax, at: Int32) throws -> Expr {
        let labels = tuple.elements.map { $0.label?.text }
        guard labels == axisLabels || labels.allSatisfy({ $0 == nil }) else {
            throw failure(.typeMismatch, at: position(of: tuple), item: "tuple \(text(of: tuple)) for an axis of (x:, y:, z:)", alternative: "write (x: 0, y: 1, z: 0)")
        }
        let parts = try tuple.elements.map { element -> Expr in
            let numberAt = position(of: element.expression)
            if case .unboundedNumber = try classify(element.expression, hasLocalizedOverload: false, takesRange: false) {
                throw failure(.wrongArguments, at: numberAt, item: "axis number \(text(of: element.expression)), which is not finite")
            }
            let value = try coerce(try expression(element.expression, expected: .double), to: .double, syntax: element.expression)
            if !isProbingValues, let number = literalNumber(value), !(abs(number) <= maximumViewNumber) {
                throw failure(.wrongArguments, at: numberAt, item: "view number \(text(of: element.expression)) is beyond the limit of 1e9")
            }
            return value
        }
        return Expr(.view(api: axisAPI, arguments: parts), type: .view, position: at)
    }

    private func valueIndexExpression(_ value: ViewCallValue, parameter: ViewAPIParameter, at: Int32) throws -> Expr {
        switch value {
        case .valueMember(let base, let name):
            guard let index = valueIndex(parameter, base: base, name: name) else {
                throw failure(.unsupportedMember, at: at, item: "value \(name)")
            }
            try requireAvailableValue(name, base: base, of: parameter.valueType, at: at)
            return Expr(.integerLiteral(index, Double(index)), type: .int, position: at)
        case .valueChoice(let condition, let first, let second):
            let test = try coerceResolved(try resolveFolded(condition, expected: .bool), to: .bool, at: condition.position(using: self))
            let then = try valueIndexExpression(first, parameter: parameter, at: at)
            let otherwise = try valueIndexExpression(second, parameter: parameter, at: at)
            return Expr(.ternary(test, then, otherwise), type: .int, position: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "value argument")
        }
    }

    func literalNumber(_ value: Expr) -> Double? {
        switch value.kind {
        case .integerLiteral(_, let number), .floatLiteral(let number): number
        case .negate(let operand): literalNumber(operand).map { -$0 }
        default: nil
        }
    }

    private func isStringLiteral(_ syntax: ExprSyntax) -> Bool {
        if let tuple = syntax.as(TupleExprSyntax.self), tuple.elements.count == 1, let element = tuple.elements.first {
            return isStringLiteral(element.expression)
        }
        return syntax.is(StringLiteralExprSyntax.self)
    }

    func localizedStringValue(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr? {
        guard importsSwiftUI, let expected, case .swiftUIValue(let name) = solver.shallow(expected), localizedValueTypes.contains(name),
              let literal = syntax.as(StringLiteralExprSyntax.self) else {
            return nil
        }
        let at = position(of: syntax)
        try rejectMarkdownLinkOnIOS(literal, at: at)
        let type = TypeRef.swiftUIValue(name)
        guard literal.segments.contains(where: { $0.is(ExpressionSegmentSyntax.self) }) else {
            let plain = try expression(syntax, expected: .string)
            return Expr(.view(api: interpolationAPI, arguments: [plain]), type: type, position: at)
        }
        let key = try interpolatedKey(syntax, at: at)
        if type == localizedResourceType {
            try requireResourceParts(key, at: at)
        }
        return Expr(key.kind, type: type, position: at)
    }

    private func rejectMarkdownLinkOnIOS(_ literal: StringLiteralExprSyntax, at: Int32) throws {
        guard platform == .iOS else { return }
        let text = processedText(of: literal)
        guard mayHoldALink(text) else { return }
        if text.utf8.count > longestLiteralCheckedForLinks {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "a string literal over \(longestLiteralCheckedForLinks / 1024) KB with link characters on iOS, too long to check for Markdown links",
                alternative: "split the text into shorter literals, or show it with Text(verbatim:)"
            )
        }
        guard hasBracketBeforeLinkTarget(text) || hasAngleBracketAutolink(text) || markdownParsesALink(text) else { return }
        throw failure(
            .unsupportedSyntax,
            at: at,
            item: "a Markdown link, web address or email address in a string literal on iOS, whose long-press preview offers to open and share the URL outside the program",
            alternative: "write the words without link syntax or an address, show the text with Text(verbatim:), or use Link(\"Title\", destination: url)"
        )
    }

    private var longestLiteralCheckedForLinks: Int { 16 * 1024 }

    private func mayHoldALink(_ text: String) -> Bool {
        text.utf8.contains { $0 == UInt8(ascii: ":") || $0 == UInt8(ascii: "@") || $0 == UInt8(ascii: ".") || $0 == UInt8(ascii: "[") || $0 == UInt8(ascii: "<") }
    }

    private func hasBracketBeforeLinkTarget(_ text: String) -> Bool {
        let bytes = Array(text.utf8)
        guard let opening = bytes.firstIndex(of: UInt8(ascii: "[")) else { return false }
        var index = opening + 1
        while index + 1 < bytes.count {
            if bytes[index] == UInt8(ascii: "]"), bytes[index + 1] == UInt8(ascii: "(") { return true }
            index += 1
        }
        return false
    }

    private func hasAngleBracketAutolink(_ text: String) -> Bool {
        let bytes = Array(text.utf8)
        var index = 0
        while index < bytes.count {
            guard bytes[index] == UInt8(ascii: "<") else {
                index += 1
                continue
            }
            switch autolinkEnd(in: bytes, openingAt: index) {
            case .found:
                return true
            case .failedInScheme(let next), .failedInTarget(let next):
                index = next
            }
        }
        return false
    }

    private enum AutolinkScan {
        case found
        case failedInScheme(next: Int)
        case failedInTarget(next: Int)
    }

    private func autolinkEnd(in bytes: [UInt8], openingAt opening: Int) -> AutolinkScan {
        var index = opening + 1
        guard index < bytes.count, isASCIILetter(bytes[index]) else { return .failedInScheme(next: index) }
        index += 1
        while index < bytes.count, isSchemeCharacter(bytes[index]) { index += 1 }
        guard index < bytes.count, bytes[index] == UInt8(ascii: ":") else { return .failedInScheme(next: index) }
        index += 1
        let targetStart = index
        while index < bytes.count, bytes[index] != UInt8(ascii: ">"), !isASCIIWhitespace(bytes[index]) { index += 1 }
        if index < bytes.count, bytes[index] == UInt8(ascii: ">"), index > targetStart { return .found }
        return .failedInTarget(next: max(index, opening + 1))
    }

    private func isASCIILetter(_ byte: UInt8) -> Bool {
        (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(byte) || (UInt8(ascii: "A")...UInt8(ascii: "Z")).contains(byte)
    }

    private func isSchemeCharacter(_ byte: UInt8) -> Bool {
        isASCIILetter(byte) || (UInt8(ascii: "0")...UInt8(ascii: "9")).contains(byte) || byte == UInt8(ascii: "+") || byte == UInt8(ascii: ".") || byte == UInt8(ascii: "-")
    }

    private func isASCIIWhitespace(_ byte: UInt8) -> Bool {
        byte == UInt8(ascii: " ") || byte == UInt8(ascii: "\t") || byte == UInt8(ascii: "\n") || byte == UInt8(ascii: "\r") || byte == 0x0B || byte == 0x0C
    }

    private func markdownParsesALink(_ text: String) -> Bool {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        guard let parsed = try? AttributedString(markdown: text, options: options) else { return true }
        return parsed.runs.contains { $0.link != nil }
    }

    private func processedText(of literal: StringLiteralExprSyntax) -> String {
        if let value = literal.representedLiteralValue {
            return value
        }
        return literal.segments.map { segment in
            guard let text = segment.as(StringSegmentSyntax.self) else { return "x" }
            let single = literal.with(\.segments, StringLiteralSegmentListSyntax([.stringSegment(text)]))
            return single.representedLiteralValue ?? text.content.text
        }.joined()
    }

    private func requireResourceParts(_ key: Expr, at: Int32) throws {
        guard case .view(_, let parts) = key.kind else { return }
        for part in parts.compactMap({ $0 }) {
            switch part.kind {
            case .stringLiteral: continue
            case .view(let api, _) where api == stringPartAPI: continue
            default: break
            }
            let type = solver.shallow(part.type)
            if type == .int || type == .double { continue }
            throw failure(.unsupportedSyntax, at: at, item: "this interpolation in a LocalizedStringResource", alternative: "interpolate Int, Double or String values")
        }
    }

    private func interpolatedKey(_ syntax: ExprSyntax, at: Int32) throws -> Expr {
        if let literal = syntax.as(StringLiteralExprSyntax.self) {
            for segment in literal.segments {
                if let part = segment.as(ExpressionSegmentSyntax.self)?.expressions.first?.expression, isStringLiteral(part) {
                    throw failure(.unsupportedSyntax, at: at, item: "string literal inside an interpolation")
                }
            }
        }
        let start = solver.variableCount
        let outerLiteral = formattedKeyLiteral
        formattedKeyLiteral = syntax.as(StringLiteralExprSyntax.self)?.id
        defer { formattedKeyLiteral = outerLiteral }
        let value = try expression(syntax, expected: .string)
        solver.applyLiteralDefaults(from: start)
        guard case .interpolation(let parts) = value.kind else {
            throw failure(.unsupportedSyntax, at: at, item: "interpolation in a view argument")
        }
        let arguments = try parts.map { part -> Expr? in
            switch part.kind {
            case .stringLiteral:
                return part
            default:
                break
            }
            if isFormattedPart(part) { return part }
            switch solver.shallow(part.type) {
            case .int, .double:
                return part
            case .string:
                return Expr(.view(api: stringPartAPI, arguments: [part]), type: .view, position: at)
            case .swiftUIValue(let name) where name == textValueType:
                return Expr(.view(api: textPartAPI, arguments: [part]), type: .view, position: at)
            case .swiftUIValue:
                throw failure(.unsupportedSyntax, at: at, item: "interpolation of \(solver.describe(part.type)) in a view")
            case .view, .function, .void, .stateBox, .variable, .sequence, .range:
                throw failure(.unsupportedSyntax, at: at, item: "interpolation of \(solver.describe(part.type)) in a view", alternative: "use String(value)")
            case .date:
                throw failure(.unsupportedSyntax, at: at, item: "interpolation of a Date in a view", alternative: "interpolate date.formatted(...), or write Text(date, style: .date)")
            case .bool, .uuid, .array, .optional, .structure, .enumeration, .substring, .character:
                let described = Expr(.interpolation([part]), type: .string, position: part.position)
                return Expr(.view(api: stringPartAPI, arguments: [described]), type: .view, position: at)
            }
        }
        return Expr(.view(api: interpolationAPI, arguments: arguments), type: .view, position: at)
    }

    func unbackticked(_ name: String) -> String {
        name.count > 2 && name.hasPrefix("`") && name.hasSuffix("`") ? String(name.dropFirst().dropLast()) : name
    }

    func boundValueType(_ kind: ViewParameterKind) -> TypeRef? {
        switch kind {
        case .boolBinding: .bool
        case .stringBinding: .string
        case .intBinding: .int
        case .doubleBinding: .double
        default: nil
        }
    }

    private func scalarType(_ kind: ViewParameterKind) -> TypeRef {
        switch kind {
        case .double, .cgFloat: .double
        case .int: .int
        case .bool: .bool
        default: .string
        }
    }
}

private let interpolationAPI = -1
private let stringPartAPI = -2

private let closedRangeAPI = -10
private let unboundedNumberAPI = -8

private let textPartAPI = -12

let maximumViewNumber = 1e9

private let axisLabels: [String?] = ["x", "y", "z"]
private let axisAPI = -18

enum ViewCallValue {
    case stringLiteral
    case interpolatedLiteral
    case integerLiteral
    case floatLiteral
    case booleanLiteral
    case closure(ClosureExprSyntax)
    case resolved(Expr)
    case valueMember(base: String?, name: String)
    indirect case valueChoice(condition: FoldedExpr, ViewCallValue, ViewCallValue)
    case unboundedNumber
    case valueExpression(ExprSyntax)
    case shapeExpression(ExprSyntax)
    case plottable(label: ExprSyntax, value: ExprSyntax, unit: ExprSyntax?, calendar: ExprSyntax?)
    case closedRange(SequenceExprSyntax)
    case constantBinding(ExprSyntax)
    case stringLiteralChoice(ExprSyntax)
    case viewExpression(ExprSyntax)
    case arrayLiteral(ExprSyntax)
    case axisTuple(TupleExprSyntax)
    case unbridged
}

struct ViewCallArgument {
    let label: String?
    let syntax: ExprSyntax
    let value: ViewCallValue
    var isTrailing = false
}
