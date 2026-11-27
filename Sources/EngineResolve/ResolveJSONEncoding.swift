import EngineDiagnostics
import EngineIR
import SwiftSyntax

let keyEncodingStrategyNames = ["useDefaultKeys", "convertToSnakeCase"]
let dateEncodingStrategyNames = ["deferredToDate", "iso8601", "secondsSince1970", "millisecondsSince1970"]
let encodingAlternative = "encode with try JSONEncoder().encode(item), where item's type is a struct or a String or Int raw value enum that declares Encodable or Codable, or an array, optional or [String: Value] of those"
private let encoderPropertyAlternative = "set keyEncodingStrategy, dateEncodingStrategy or outputFormatting with =, and call encode(_:)"
private let outputFormattingAlternative = "write .prettyPrinted, .sortedKeys or .withoutEscapingSlashes, or an array literal of them such as [.prettyPrinted, .sortedKeys]"
private let outputFormattingBits = ["prettyPrinted": 1, "sortedKeys": 2, "withoutEscapingSlashes": 4]
private let encoderKeyField = 0
private let encoderDateField = 2
private let encoderFormattingField = 4

final class FoundationJSONEncodingTypes {
    let encoder: StructDecl
    let keyStrategy: EnumDecl
    let dateStrategy: EnumDecl
    let formatting: StructDecl
    let encodingError: EnumDecl
    let outcome: StructDecl
    let tape: Variable

    init(main: FunctionDecl, tapeEntry: StructDecl) {
        keyStrategy = Self.enumeration("JSONEncoder.KeyEncodingStrategy", keyEncodingStrategyNames)
        dateStrategy = Self.enumeration("JSONEncoder.DateEncodingStrategy", dateEncodingStrategyNames)
        formatting = StructDecl(name: "JSONEncoder.OutputFormatting")
        formatting.fields = [StructField(name: " bits", isMutable: false, type: .int, hasDefault: false)]
        encoder = StructDecl(name: "JSONEncoder")
        encoder.fields = [
            Self.reader(" readKey", .enumeration(keyStrategy)),
            Self.writer(" writeKey", .enumeration(keyStrategy)),
            Self.reader(" readDate", .enumeration(dateStrategy)),
            Self.writer(" writeDate", .enumeration(dateStrategy)),
            Self.reader(" readFormatting", .structure(formatting)),
            Self.writer(" writeFormatting", .structure(formatting)),
        ]
        encodingError = EnumDecl(name: "EncodingError")
        encodingError.cases = [EnumCaseDecl(name: "invalidValue", index: 0, payload: [EnumPayloadField(label: " description", type: .string)])]
        outcome = StructDecl(name: " JSONEncodeOutcome")
        outcome.fields = [
            StructField(name: "status", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "bytes", isMutable: false, type: .array(.int), hasDefault: false),
            StructField(name: "description", isMutable: false, type: .string, hasDefault: false),
        ]
        tape = Variable(name: "json.encodeTape", isMutable: true, type: .array(.structure(tapeEntry)), owner: main)
        tape.isGlobal = true
        tape.isFileScope = true
    }

    private static func reader(_ name: String, _ type: TypeRef) -> StructField {
        StructField(name: name, isMutable: false, type: .function(parameters: [], result: type), hasDefault: false)
    }

    private static func writer(_ name: String, _ type: TypeRef) -> StructField {
        StructField(name: name, isMutable: false, type: .function(parameters: [type], result: .void), hasDefault: false)
    }

    private static func enumeration(_ name: String, _ cases: [String]) -> EnumDecl {
        let declaration = EnumDecl(name: name)
        declaration.cases = cases.enumerated().map { EnumCaseDecl(name: $0.element, index: $0.offset, payload: []) }
        return declaration
    }
}

struct EncodablePlan {
    let encodedFields: [(field: Int, key: String)]
}

private struct TapeWriter {
    let resolver: Resolver
    let entry: StructDecl
    let tape: Variable
    let owner: FunctionDecl
    let at: Int32

    private func local(_ type: TypeRef) -> Variable {
        Variable(name: "", isMutable: false, type: type, owner: owner)
    }

    private func read(_ variable: Variable) -> Expr {
        Expr(.variable(variable), type: variable.type, position: at)
    }

    private func integer(_ value: Int) -> Expr {
        Expr(.integerLiteral(value, Double(value)), type: .int, position: at)
    }

    private var noText: Expr {
        Expr(.stringLiteral(""), type: .string, position: at)
    }

    private func relabeled(_ value: Expr, as type: TypeRef) -> Expr {
        let result = Variable(name: "", isMutable: true, type: value.type, owner: owner)
        return Expr(.viewStatements([.assign(target: read(result), value: value, position: at)], result: result), type: type, position: at)
    }

    private func append(raw: Expr, text: Expr) -> Stmt {
        let made = Expr(.structInit(entry, [raw, text]), type: .structure(entry), position: at)
        return .expression(Expr(.builtin(.arrayAppend, [read(tape), made]), type: .void, position: at))
    }

    private func appendRaw(_ value: Expr) -> Stmt {
        append(raw: value, text: noText)
    }

    private func appendText(_ value: Expr) -> Stmt {
        append(raw: integer(0), text: value)
    }

    func statements(_ type: TypeRef, _ value: Expr) -> [Stmt] {
        switch resolver.solver.shallow(type) {
        case .int:
            return [appendRaw(value)]
        case .double, .bool, .date, .enumeration:
            return [appendRaw(relabeled(value, as: .int))]
        case .string:
            return [appendText(value)]
        case .uuid:
            return [appendText(Expr(.builtin(.uuidString, [value]), type: .string, position: at))]
        case .optional(let wrapped):
            let unwrapped = local(wrapped)
            return [.ifElse([.optionalBinding(unwrapped, value)], then: [appendRaw(integer(1))] + statements(wrapped, read(unwrapped)), otherwise: [appendRaw(integer(0))])]
        case .array(let element):
            return elements(of: value, as: element) { item in statements(element, item) }
        case .sequence(.dictionary, let pairType):
            guard case .structure(let pair) = resolver.solver.shallow(pairType), pair.fields.count == 2 else { return [] }
            let valueType = pair.fields[1].type
            return elements(of: relabeled(value, as: .array(pairType)), as: pairType) { item in
                [appendText(Expr(.field(item, 0), type: .string, position: at))] + statements(valueType, Expr(.field(item, 1), type: valueType, position: at))
            }
        case .structure(let structure) where resolver.isURLStructure(structure):
            return [appendText(Expr(.field(value, 0), type: .string, position: at))]
        case .structure(let structure):
            guard let function = resolver.encodeFunctions[ObjectIdentifier(structure)] else { return [] }
            return [.expression(Expr(.call(function, [value]), type: .void, position: at))]
        default:
            return []
        }
    }

    private func elements(of value: Expr, as element: TypeRef, body: (Expr) -> [Stmt]) -> [Stmt] {
        let held = local(.array(element))
        let item = local(element)
        return [
            .declare(held, value),
            appendRaw(Expr(.builtin(.arrayCount, [read(held)]), type: .int, position: at)),
            .forArray(item, array: read(held), body: body(read(item)), target: JumpTarget()),
        ]
    }
}

extension Resolver {
    var jsonEncoding: FoundationJSONEncodingTypes {
        if let foundationJSONEncoding { return foundationJSONEncoding }
        let made = FoundationJSONEncodingTypes(main: main, tapeEntry: json.tapeEntry)
        for structure in [made.encoder, made.formatting, made.outcome] {
            members[ObjectIdentifier(structure)] = NominalMembers()
        }
        for enumeration in [made.keyStrategy, made.dateStrategy, made.encodingError] {
            members[ObjectIdentifier(enumeration)] = NominalMembers()
        }
        foundationJSONEncoding = made
        registerErrorType(.enumeration(made.encodingError))
        return made
    }

    func isJSONEncoder(_ type: TypeRef) -> Bool {
        guard let foundationJSONEncoding, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === foundationJSONEncoding.encoder
    }

    func isEncodingError(_ type: TypeRef) -> Bool {
        guard let foundationJSONEncoding, case .enumeration(let enumeration) = solver.shallow(type) else { return false }
        return enumeration === foundationJSONEncoding.encodingError
    }

    func isJSONTape(_ variable: Variable) -> Bool {
        variable === foundationJSON?.tape || variable === foundationJSON?.cursor || variable === foundationJSONEncoding?.tape
    }

    private func isFreshCoder(_ value: Expr) -> Bool {
        guard case .viewStatements(let statements, _) = value.kind, case .assign(_, let made, _)? = statements.last,
              case .structInit(let declaration, _) = made.kind else { return false }
        return declaration === foundationJSON?.decoder || declaration === foundationJSONEncoding?.encoder
    }

    func recordFreshCoder(_ variable: Variable, value: Expr) {
        guard !variable.isMutable, isFreshCoder(value) else { return }
        freshCoderLocals[ObjectIdentifier(variable)] = (variable, scope)
    }

    func requireConfigurableCoder(_ base: Expr, named kind: String, at: Int32) throws {
        let alternative = "set every setting with a plain statement right after let coder = \(kind)(), in the same block and before the first encode, decode or other use, to a value written out such as .convertToSnakeCase, or create, set and return it in a closure called in place, as in let coder: \(kind) = { let made = \(kind)(); ...; return made }()"
        guard case .variable(let variable) = base.kind else {
            throw failure(.unsupportedSyntax, at: at, item: "changing a setting of a \(kind) that is stored or reached through another value", alternative: alternative)
        }
        let identity = ObjectIdentifier(variable)
        guard let fresh = freshCoderLocals[identity], fresh.variable === variable, variable.owner === currentFunction else {
            throw failure(.unsupportedSyntax, at: at, item: "changing a setting of the \(kind) \(variable.name), which this function did not create with \(kind)() in a let", alternative: alternative)
        }
        guard fresh.scope === scope else {
            throw failure(.unsupportedSyntax, at: at, item: "changing a setting of \(variable.name) inside a block, branch, loop or defer it was not made in", alternative: alternative)
        }
        guard !coderLocalsUsedBeforeTarget.contains(identity) else {
            throw failure(.unsupportedSyntax, at: at, item: "changing a setting of \(variable.name) after it was used", alternative: alternative)
        }
        usedCoderLocals = coderLocalsUsedBeforeTarget
    }

    func requireWrittenOutSetting(_ value: FoldedExpr, named kind: String) throws {
        guard case .leaf(let syntax) = value, let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil else {
            throw failure(.unsupportedSyntax, at: value.position(using: self), item: "a \(kind) setting that is not written out", alternative: "write the value itself, such as .convertToSnakeCase or .iso8601")
        }
    }

    func isFoundationJSONError(_ type: TypeRef) -> Bool {
        isDecodingError(type) || isEncodingError(type)
    }

    func newEncoder(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.isEmpty else {
            throw failure(.unsupportedMember, at: at, item: "JSONEncoder(\(labelList(callArguments)))", alternative: "write JSONEncoder() and set its strategies")
        }
        let types = jsonEncoding
        let settings: [(Variable, Expr)] = [
            (Variable(name: "", isMutable: true, type: .enumeration(types.keyStrategy), owner: currentFunction), Expr(.enumCase(types.keyStrategy, 0, []), type: .enumeration(types.keyStrategy), position: at)),
            (Variable(name: "", isMutable: true, type: .enumeration(types.dateStrategy), owner: currentFunction), Expr(.enumCase(types.dateStrategy, 0, []), type: .enumeration(types.dateStrategy), position: at)),
            (Variable(name: "", isMutable: true, type: .structure(types.formatting), owner: currentFunction), formattingValue(0, at: at)),
        ]
        let result = Variable(name: "", isMutable: true, type: .structure(types.encoder), owner: currentFunction)
        var accessors: [Expr] = []
        for (variable, _) in settings {
            variable.isBoxed = true
            accessors.append(navigationClosure(named: "read encoder setting", parameters: [], result: variable.type, capturing: [variable], at: at) { _ in
                [.returnValue(Expr(.variable(variable), type: variable.type, position: at), position: at)]
            })
            accessors.append(navigationClosure(named: "write encoder setting", parameters: [variable.type], capturing: [variable], at: at) { parameters in
                [.assign(target: Expr(.variable(variable), type: variable.type, position: at), value: Expr(.variable(parameters[0]), type: variable.type, position: at), position: at)]
            })
        }
        let made = Expr(.structInit(types.encoder, accessors), type: result.type, position: at)
        return Expr(.viewStatements(settings.map { .declare($0.0, $0.1) } + [
            .assign(target: Expr(.variable(result), type: result.type, position: at), value: made, position: at),
        ], result: result), type: result.type, position: at)
    }

    private func encoderSetting(_ field: Int, of base: Expr, at: Int32) -> Expr {
        let reader = Expr(.field(base, field), type: jsonEncoding.encoder.fields[field].type, position: at)
        guard case .function(_, let result) = reader.type else { return reader }
        return Expr(.closureCall(reader, []), type: result, position: at)
    }

    func encoderMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        let fields = ["keyEncodingStrategy": encoderKeyField, "dateEncodingStrategy": encoderDateField, "outputFormatting": encoderFormattingField]
        guard let field = fields[name] else {
            throw failure(.unsupportedMember, at: at, item: "JSONEncoder.\(name)", alternative: encoderPropertyAlternative)
        }
        guard resolvingAssignmentTarget, coderSettingTarget == at else {
            throw failure(.unsupportedMember, at: at, item: "reading JSONEncoder.\(name)", alternative: encoderPropertyAlternative)
        }
        return encoderSetting(field, of: base, at: at)
    }

    func encoderStrategyWrite(_ place: Expr, operatorName: String, value: FoldedExpr, at: Int32) throws -> Stmt? {
        guard case .closureCall(let reader, let arguments) = place.kind, arguments.isEmpty, case .field(let base, let index) = reader.kind,
              isJSONEncoder(base.type), [encoderKeyField, encoderDateField, encoderFormattingField].contains(index) else {
            return nil
        }
        guard operatorName == "=" else {
            throw failure(.unsupportedMember, at: at, item: "'\(operatorName)' on a JSONEncoder setting", alternative: encoderPropertyAlternative)
        }
        try requireConfigurableCoder(base, named: "JSONEncoder", at: at)
        let newValue: Expr
        if index == encoderFormattingField {
            newValue = formattingValue(try outputFormatting(value), at: at)
        } else {
            try requireWrittenOutSetting(value, named: "JSONEncoder")
            newValue = try coerceResolved(try resolveFolded(value, expected: place.type), to: place.type, at: value.position(using: self))
        }
        let writer = Expr(.field(base, index + 1), type: jsonEncoding.encoder.fields[index + 1].type, position: at)
        return .expression(Expr(.closureCall(writer, [newValue]), type: .void, position: at))
    }

    private func formattingValue(_ bits: Int, at: Int32) -> Expr {
        let types = jsonEncoding
        return Expr(.structInit(types.formatting, [integerConstant(bits, at: at)]), type: .structure(types.formatting), position: at)
    }

    private func outputFormatting(_ value: FoldedExpr) throws -> Int {
        guard case .leaf(let syntax) = value else {
            throw failure(.unsupportedSyntax, at: value.position(using: self), item: "this output formatting", alternative: outputFormattingAlternative)
        }
        guard let array = syntax.as(ArrayExprSyntax.self) else { return try outputFormattingBit(syntax) }
        var bits = 0
        for element in array.elements {
            bits |= try outputFormattingBit(element.expression)
        }
        return bits
    }

    private func outputFormattingBit(_ syntax: ExprSyntax) throws -> Int {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.base == nil, member.declName.argumentNames == nil,
              let bit = outputFormattingBits[member.declName.baseName.text] else {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "output formatting \(text(of: syntax))", alternative: outputFormattingAlternative)
        }
        return bit
    }

    func encoderMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard name == "encode" else {
            throw failure(.unsupportedMember, at: at, item: "JSONEncoder.\(name)", alternative: encodingAlternative)
        }
        guard callArguments.items.count == 1, callArguments.items[0].label == nil else {
            throw failure(.wrongArguments, at: at, item: "encode(\(labelList(callArguments)))", alternative: encodingAlternative)
        }
        let argument = callArguments.items[0].value
        let held = Variable(name: "", isMutable: false, type: base.type, owner: currentFunction)
        let start = solver.variableCount
        let value = try expression(argument, expected: nil)
        solver.applyLiteralDefaults(from: start)
        guard !solver.isUnresolved(value.type), let schema = codingSchema(value.type, .encoding) else {
            throw failure(.unsupportedType, at: position(of: argument), item: "encoding \(solver.describe(value.type))", alternative: encodingAlternative)
        }
        guard isCoveredByTry else {
            throw failure(.unhandledError, at: at, item: "call to encode can throw but is not marked with try", alternative: "write try encoder.encode(...), or try? to ignore errors")
        }
        try requireErrorHandled(at: at)
        usesJSONEncodeTape = true
        return encodeCall(held: held, base: base, value: value, schema: schema, at: at)
    }

    private func encodeCall(held: Variable, base: Expr, value: Expr, schema: String, at: Int32) -> Expr {
        let types = jsonEncoding
        func read(_ variable: Variable) -> Expr {
            Expr(.variable(variable), type: variable.type, position: at)
        }
        let encoded = Variable(name: "", isMutable: false, type: value.type, owner: currentFunction)
        let saved = Variable(name: "", isMutable: false, type: types.tape.type, owner: currentFunction)
        let written = Variable(name: "", isMutable: false, type: types.tape.type, owner: currentFunction)
        let outcome = Variable(name: "", isMutable: false, type: .structure(types.outcome), owner: currentFunction)
        let result = Variable(name: "", isMutable: true, type: dataType, owner: currentFunction)
        let writer = TapeWriter(resolver: self, entry: json.tapeEntry, tape: types.tape, owner: currentFunction, at: at)
        let strategies = [encoderKeyField, encoderDateField].map { field -> Expr in
            let setting = encoderSetting(field, of: read(held), at: at)
            let relabel = Variable(name: "", isMutable: true, type: setting.type, owner: currentFunction)
            return Expr(.viewStatements([.assign(target: read(relabel), value: setting, position: at)], result: relabel), type: .int, position: at)
        }
        let bits = Expr(.field(encoderSetting(encoderFormattingField, of: read(held), at: at), 0), type: .int, position: at)
        let settings = strategies + [bits]
        let call = library(.jsonEncode, [read(written), Expr(.stringLiteral(schema), type: .string, position: at)] + settings, outcome.type, at: at)
        let status = Expr(.field(read(outcome), 0), type: .int, position: at)
        let description = Expr(.field(read(outcome), 2), type: .string, position: at)
        let error = Expr(.enumCase(types.encodingError, 0, [description]), type: .enumeration(types.encodingError), position: at)
        let boxed = Expr(.enumCase(anyError, errorCaseIndex(of: .enumeration(types.encodingError)) ?? 0, [error]), type: anyErrorType, position: at)
        let failed = Expr(.comparison(.notEqual, status, integerConstant(0, at: at)), type: .bool, position: at)
        let statements: [Stmt] = [
            .declare(held, base),
            .declare(encoded, value),
            .declare(saved, read(types.tape)),
            .assign(target: read(types.tape), value: Expr(.arrayLiteral([]), type: types.tape.type, position: at), position: at),
        ] + writer.statements(value.type, read(encoded)) + [
            .declare(written, read(types.tape)),
            .assign(target: read(types.tape), value: read(saved), position: at),
            .declare(outcome, call),
            .ifElse([.boolean(failed)], then: [.throwError(storeError(boxed, at: at))], otherwise: []),
            .assign(target: read(result), value: dataValue(bytes: Expr(.field(read(outcome), 1), type: .array(.int), position: at), at: at), position: at),
        ]
        return Expr(.viewStatements(statements, result: result), type: dataType, position: at)
    }

    func makeEncodeFunctions() {
        for (structure, at) in encodableStructDeclarations where encodablePlans[ObjectIdentifier(structure)] != nil && encodeFunctions[ObjectIdentifier(structure)] == nil {
            let function = FunctionDecl(name: "encode \(structure.name)", position: at)
            function.parameters = [Parameter(label: nil, variable: Variable(name: "", isMutable: false, type: .structure(structure), owner: function), defaultValue: nil)]
            allFunctions.append(function)
            encodeFunctions[ObjectIdentifier(structure)] = function
        }
        for (structure, at) in encodableStructDeclarations {
            guard let plan = encodablePlans[ObjectIdentifier(structure)], let function = encodeFunctions[ObjectIdentifier(structure)], function.body.isEmpty,
                  let parameter = function.parameters.first?.variable else { continue }
            let writer = TapeWriter(resolver: self, entry: json.tapeEntry, tape: jsonEncoding.tape, owner: function, at: at)
            let value = Expr(.variable(parameter), type: parameter.type, position: at)
            function.body = plan.encodedFields.flatMap { encoded in
                let field = structure.fields[encoded.field]
                return writer.statements(field.type, Expr(.field(value, encoded.field), type: field.type, position: at))
            } + [.returnValue(nil, position: at)]
        }
    }

    func finishJSONEncoding() {
        guard let foundationJSONEncoding, usesJSONEncodeTape else { return }
        main.body = [.declare(foundationJSONEncoding.tape, Expr(.arrayLiteral([]), type: foundationJSONEncoding.tape.type, position: 0))] + main.body
    }

    func encodingErrorDescription(_ value: Expr, at: Int32) -> Expr {
        let result = Variable(name: "", isMutable: true, type: .string, owner: currentFunction)
        let payload = Variable(name: "", isMutable: false, type: .string, owner: currentFunction)
        let only = SwitchCase(
            patterns: [.enumCase(0, [.binding(payload)])],
            guardCondition: nil,
            body: [.assign(target: Expr(.variable(result), type: .string, position: at), value: Expr(.variable(payload), type: .string, position: at), position: at)]
        )
        return Expr(.viewStatements([.switchOver(value, [only], target: JumpTarget())], result: result), type: .string, position: at)
    }
}
