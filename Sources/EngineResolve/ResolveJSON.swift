import EngineDiagnostics
import EngineIR
import Foundation
import SwiftSyntax

let decodingErrorCaseNames = ["typeMismatch", "valueNotFound", "keyNotFound", "dataCorrupted"]
let keyDecodingStrategyNames = ["useDefaultKeys", "convertFromSnakeCase"]
let dateDecodingStrategyNames = ["deferredToDate", "iso8601", "secondsSince1970", "millisecondsSince1970"]
let jsonAlternative = "decode with try JSONDecoder().decode(Item.self, from: data), where Item is a struct or a String or Int raw value enum that declares Decodable or Codable"
private let codingAlternative = "declare Decodable or Codable and let Swift synthesize the conformance, renaming keys with enum CodingKeys: String, CodingKey"

final class FoundationJSONTypes {
    let data: StructDecl
    let decoder: StructDecl
    let keyStrategy: EnumDecl
    let dateStrategy: EnumDecl
    let decodingError: EnumDecl
    let tapeEntry: StructDecl
    let outcome: StructDecl
    let tape: Variable
    let cursor: Variable

    init(main: FunctionDecl) {
        data = StructDecl(name: "Data")
        data.fields = [StructField(name: " bytes", isMutable: false, type: .array(.int), hasDefault: false)]
        keyStrategy = Self.enumeration("JSONDecoder.KeyDecodingStrategy", keyDecodingStrategyNames)
        dateStrategy = Self.enumeration("JSONDecoder.DateDecodingStrategy", dateDecodingStrategyNames)
        decoder = StructDecl(name: "JSONDecoder")
        decoder.fields = [
            StructField(name: " readKey", isMutable: false, type: .function(parameters: [], result: .enumeration(keyStrategy)), hasDefault: false),
            StructField(name: " writeKey", isMutable: false, type: .function(parameters: [.enumeration(keyStrategy)], result: .void), hasDefault: false),
            StructField(name: " readDate", isMutable: false, type: .function(parameters: [], result: .enumeration(dateStrategy)), hasDefault: false),
            StructField(name: " writeDate", isMutable: false, type: .function(parameters: [.enumeration(dateStrategy)], result: .void), hasDefault: false),
        ]
        decodingError = EnumDecl(name: "DecodingError")
        decodingError.cases = decodingErrorCaseNames.enumerated().map {
            EnumCaseDecl(name: $0.element, index: $0.offset, payload: [EnumPayloadField(label: " description", type: .string)])
        }
        tapeEntry = StructDecl(name: " JSONTapeEntry")
        tapeEntry.fields = [
            StructField(name: "raw", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "text", isMutable: false, type: .string, hasDefault: false),
        ]
        outcome = StructDecl(name: " JSONDecodeOutcome")
        outcome.fields = [
            StructField(name: "status", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "tape", isMutable: false, type: .array(.structure(tapeEntry)), hasDefault: false),
            StructField(name: "description", isMutable: false, type: .string, hasDefault: false),
        ]
        tape = Variable(name: "json.tape", isMutable: true, type: .array(.structure(tapeEntry)), owner: main)
        cursor = Variable(name: "json.cursor", isMutable: true, type: .int, owner: main)
        for variable in [tape, cursor] {
            variable.isGlobal = true
            variable.isFileScope = true
        }
    }

    private static func enumeration(_ name: String, _ cases: [String]) -> EnumDecl {
        let declaration = EnumDecl(name: name)
        declaration.cases = cases.enumerated().map { EnumCaseDecl(name: $0.element, index: $0.offset, payload: []) }
        return declaration
    }
}

struct DecodablePlan {
    let decodedFields: [(field: Int, key: String)]
    let decodeOrder: [Int]
}

struct DecodableEnumPlan {
    let rawValues: [RawValue]
}

enum CodingDirection {
    case decoding
    case encoding
}

final class CodableFieldChecks {
    private unowned let resolver: Resolver
    private var known: [ObjectIdentifier: Bool] = [:]
    private var knownForEncoding: [ObjectIdentifier: Bool] = [:]
    private var visiting: Set<ObjectIdentifier> = []

    init(resolver: Resolver) {
        self.resolver = resolver
    }

    func isCodable(_ type: TypeRef, _ direction: CodingDirection) -> Bool {
        switch resolver.solver.shallow(type) {
        case .int, .double, .bool, .string, .date, .uuid:
            return true
        case .optional(let wrapped), .array(let wrapped):
            return isCodable(wrapped, direction)
        case .sequence(.dictionary, let pairType):
            guard case .structure(let pair) = resolver.solver.shallow(pairType), pair.fields.count == 2,
                  resolver.solver.shallow(pair.fields[0].type) == .string else { return false }
            return isCodable(pair.fields[1].type, direction)
        case .structure(let structure) where resolver.isURLStructure(structure):
            return true
        case .structure(let structure):
            return isCodable(structure, direction)
        case .enumeration(let enumeration):
            return resolver.codingSchema(.enumeration(enumeration), direction) != nil
        default:
            return false
        }
    }

    private func isCodable(_ structure: StructDecl, _ direction: CodingDirection) -> Bool {
        let identity = ObjectIdentifier(structure)
        if let answer = direction == .decoding ? known[identity] : knownForEncoding[identity] { return answer }
        guard visiting.insert(identity).inserted else { return true }
        defer { visiting.remove(identity) }
        let fields: [Int]? = switch direction {
        case .decoding: resolver.decodablePlans[identity]?.decodedFields.map(\.field)
        case .encoding: resolver.encodablePlans[identity]?.encodedFields.map(\.field)
        }
        let answer = fields.map { $0.allSatisfy { isCodable(structure.fields[$0].type, direction) } } ?? false
        if direction == .decoding { known[identity] = answer } else { knownForEncoding[identity] = answer }
        return answer
    }
}

private struct TapeReader {
    let resolver: Resolver
    let types: FoundationJSONTypes
    let owner: FunctionDecl
    let at: Int32

    func local(_ type: TypeRef, mutable: Bool = false) -> Variable {
        Variable(name: "", isMutable: mutable, type: type, owner: owner)
    }

    func read(_ variable: Variable) -> Expr {
        Expr(.variable(variable), type: variable.type, position: at)
    }

    func integer(_ value: Int) -> Expr {
        Expr(.integerLiteral(value, Double(value)), type: .int, position: at)
    }

    func entry() -> Expr {
        let entryType = TypeRef.structure(types.tapeEntry)
        let result = local(entryType, mutable: true)
        let element = Expr(.subscriptGet(read(types.tape), read(types.cursor)), type: entryType, position: at)
        return Expr(.viewStatements([
            .assign(target: read(result), value: element, position: at),
            .compoundAssign(.add, target: read(types.cursor), value: integer(1), position: at),
        ], result: result), type: entryType, position: at)
    }

    func raw() -> Expr {
        Expr(.field(entry(), 0), type: .int, position: at)
    }

    func text() -> Expr {
        Expr(.field(entry(), 1), type: .string, position: at)
    }

    func relabeled(_ value: Expr, as type: TypeRef) -> Expr {
        let result = local(value.type, mutable: true)
        return Expr(.viewStatements([.assign(target: read(result), value: value, position: at)], result: result), type: type, position: at)
    }

    func value(_ type: TypeRef) -> Expr {
        switch resolver.solver.shallow(type) {
        case .int: return raw()
        case .double: return relabeled(raw(), as: .double)
        case .bool: return relabeled(raw(), as: .bool)
        case .date: return relabeled(raw(), as: .date)
        case .string: return text()
        case .uuid:
            let parsed = Expr(.builtin(.uuidParse, [text()]), type: .optional(.uuid), position: at)
            return Expr(.forceUnwrap(parsed), type: .uuid, position: at)
        case .optional(let wrapped):
            let result = local(.optional(wrapped), mutable: true)
            let present = Expr(.comparison(.notEqual, raw(), integer(0)), type: .bool, position: at)
            return Expr(.viewStatements([
                .assign(target: read(result), value: Expr(.nilLiteral, type: .optional(wrapped), position: at), position: at),
                .ifElse([.boolean(present)], then: [
                    .assign(target: read(result), value: Expr(.optionalWrap(value(wrapped)), type: .optional(wrapped), position: at), position: at),
                ], otherwise: []),
            ], result: result), type: .optional(wrapped), position: at)
        case .array(let element):
            return Expr(collected(element, count: raw(), build: { value(element) }).kind, type: .array(element), position: at)
        case .sequence(.dictionary, let pairType):
            guard case .structure(let pair) = resolver.solver.shallow(pairType), pair.fields.count == 2 else { return integer(0) }
            let valueType = pair.fields[1].type
            let entries = collected(pairType, count: raw()) {
                Expr(.structInit(pair, [text(), value(valueType)]), type: pairType, position: at)
            }
            return relabeled(entries, as: type)
        case .structure(let structure) where resolver.isURLStructure(structure):
            return Expr(.structInit(structure, [text()]), type: type, position: at)
        case .structure(let structure):
            guard let function = resolver.decodeFunctions[ObjectIdentifier(structure)] else { return integer(0) }
            return Expr(.call(function, []), type: type, position: at)
        case .enumeration:
            return relabeled(raw(), as: type)
        default:
            return integer(0)
        }
    }

    private func collected(_ element: TypeRef, count: Expr, build: () -> Expr) -> Expr {
        let total = local(.int)
        let index = local(.int)
        let result = local(.array(element), mutable: true)
        let append = Expr(.builtin(.arrayAppend, [read(result), build()]), type: .void, position: at)
        return Expr(.viewStatements([
            .declare(total, count),
            .assign(target: read(result), value: Expr(.arrayLiteral([]), type: .array(element), position: at), position: at),
            .forRange(index, lower: integer(0), upper: read(total), inclusive: false, body: [.expression(append)], target: JumpTarget(), position: at),
        ], result: result), type: .array(element), position: at)
    }
}

extension Resolver {
    var json: FoundationJSONTypes {
        if let foundationJSON { return foundationJSON }
        let made = FoundationJSONTypes(main: main)
        for structure in [made.data, made.decoder, made.tapeEntry, made.outcome] {
            members[ObjectIdentifier(structure)] = NominalMembers()
        }
        for enumeration in [made.keyStrategy, made.dateStrategy, made.decodingError] {
            members[ObjectIdentifier(enumeration)] = NominalMembers()
        }
        nestedTypes[ObjectIdentifier(made.decoder), default: [:]]["KeyDecodingStrategy"] = .enumeration(made.keyStrategy)
        nestedTypes[ObjectIdentifier(made.decoder), default: [:]]["DateDecodingStrategy"] = .enumeration(made.dateStrategy)
        foundationJSON = made
        registerErrorType(.enumeration(made.decodingError))
        return made
    }

    func isFoundationJSONName(_ name: String) -> Bool {
        importsSwiftUI && ["Data", "JSONDecoder", "DecodingError", "JSONEncoder", "EncodingError"].contains(name) && structs[name] == nil && enums[name] == nil && lookup(name) == nil
    }

    func foundationJSONType(named name: String) -> TypeRef? {
        guard isFoundationJSONName(name) else { return nil }
        switch name {
        case "Data": return .structure(json.data)
        case "JSONDecoder": return .structure(json.decoder)
        case "JSONEncoder": return .structure(jsonEncoding.encoder)
        case "EncodingError": return .enumeration(jsonEncoding.encodingError)
        default: return .enumeration(json.decodingError)
        }
    }

    func isData(_ type: TypeRef) -> Bool {
        guard let foundationJSON, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === foundationJSON.data
    }

    func isJSONDecoder(_ type: TypeRef) -> Bool {
        guard let foundationJSON, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === foundationJSON.decoder
    }

    func isDecodingError(_ type: TypeRef) -> Bool {
        guard let foundationJSON, case .enumeration(let enumeration) = solver.shallow(type) else { return false }
        return enumeration === foundationJSON.decodingError
    }

    var dataType: TypeRef {
        .structure(json.data)
    }

    func dataValue(bytes: Expr, at: Int32) -> Expr {
        Expr(.structInit(json.data, [bytes]), type: dataType, position: at)
    }

    func foundationJSONCall(_ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard isFoundationJSONName(name) else { return nil }
        switch name {
        case "Data":
            return try dataInitializer(callArguments, at: at)
        case "JSONDecoder":
            guard callArguments.items.isEmpty else {
                throw failure(.unsupportedMember, at: at, item: "JSONDecoder(\(labelList(callArguments)))", alternative: "write JSONDecoder() and set its strategies")
            }
            return newDecoder(at: at)
        case "JSONEncoder":
            return try newEncoder(callArguments, at: at)
        case "EncodingError":
            _ = jsonEncoding
            throw failure(.unsupportedSyntax, at: at, item: "creating an EncodingError", alternative: "throw an error type of your own")
        default:
            throw failure(.unsupportedSyntax, at: at, item: "creating a DecodingError", alternative: "throw an error type of your own")
        }
    }

    private func dataInitializer(_ callArguments: CallArguments, at: Int32) throws -> Expr {
        if callArguments.items.isEmpty {
            return dataValue(bytes: Expr(.arrayLiteral([]), type: .array(.int), position: at), at: at)
        }
        guard callArguments.items.count == 1, let argument = callArguments.items.first, argument.label == nil,
              let member = argument.value.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "utf8", let base = member.base else {
            throw failure(
                .unsupportedMember, at: at, item: "Data(\(labelList(callArguments)))",
                alternative: "write Data(text.utf8) or Data(); programs cannot read files or URLs into Data"
            )
        }
        let text = try coerce(try expression(base, expected: .string), to: .string, syntax: base)
        return library(.dataFromString, [text], dataType, at: at)
    }

    func stringDataConversion(_ callArguments: CallArguments, at: Int32) throws -> Expr? {
        let labels = callArguments.items.map(\.label)
        guard importsSwiftUI, labels == ["data", "encoding"] || labels == ["decoding", "as"] else { return nil }
        let data = try coerce(try expression(callArguments.items[0].value, expected: dataType), to: dataType, syntax: callArguments.items[0].value)
        let second = callArguments.items[1].value
        if labels == ["data", "encoding"] {
            guard isUTF8EncodingMember(second) else {
                throw failure(.unsupportedMember, at: position(of: second), item: "String encoding \(text(of: second))", alternative: "use .utf8")
            }
            return library(.stringFromData, [data], .optional(.string), at: at)
        }
        guard text(of: second).replacingOccurrences(of: " ", with: "") == "UTF8.self" else {
            throw failure(.unsupportedMember, at: position(of: second), item: "String(decoding:as: \(text(of: second)))", alternative: "use UTF8.self")
        }
        return library(.stringDecodingData, [data], .string, at: at)
    }

    private func isUTF8EncodingMember(_ syntax: ExprSyntax) -> Bool {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "utf8" else { return false }
        return member.base == nil || member.base.map { text(of: $0) } == "String.Encoding"
    }

    func stringToData(_ base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard callArguments.items.count == 1, callArguments.items[0].label == "using", isUTF8EncodingMember(callArguments.items[0].value) else {
            throw failure(.unsupportedMember, at: at, item: "data(\(labelList(callArguments)))", alternative: "write text.data(using: .utf8) or Data(text.utf8)")
        }
        let made = library(.dataFromString, [base], dataType, at: at)
        return Expr(.optionalWrap(made), type: .optional(dataType), position: at)
    }

    func dataMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        let bytes = Expr(.field(base, 0), type: .array(.int), position: at)
        switch name {
        case "count": return Expr(.builtin(.arrayCount, [bytes]), type: .int, position: at)
        case "isEmpty": return Expr(.builtin(.arrayIsEmpty, [bytes]), type: .bool, position: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "Data.\(name)", alternative: "use count or isEmpty, turn it into a String with String(decoding: data, as: UTF8.self), or decode it with JSONDecoder")
        }
    }

    private func newDecoder(at: Int32) -> Expr {
        let types = json
        let key = Variable(name: "", isMutable: true, type: .enumeration(types.keyStrategy), owner: currentFunction)
        let date = Variable(name: "", isMutable: true, type: .enumeration(types.dateStrategy), owner: currentFunction)
        let result = Variable(name: "", isMutable: true, type: .structure(types.decoder), owner: currentFunction)
        key.isBoxed = true
        date.isBoxed = true
        func reader(_ variable: Variable) -> Expr {
            navigationClosure(named: "read strategy", parameters: [], result: variable.type, capturing: [variable], at: at) { _ in
                [.returnValue(Expr(.variable(variable), type: variable.type, position: at), position: at)]
            }
        }
        func writer(_ variable: Variable) -> Expr {
            navigationClosure(named: "write strategy", parameters: [variable.type], capturing: [variable], at: at) { parameters in
                [.assign(target: Expr(.variable(variable), type: variable.type, position: at), value: Expr(.variable(parameters[0]), type: variable.type, position: at), position: at)]
            }
        }
        return Expr(.viewStatements([
            .declare(key, Expr(.enumCase(types.keyStrategy, 0, []), type: key.type, position: at)),
            .declare(date, Expr(.enumCase(types.dateStrategy, 0, []), type: date.type, position: at)),
            .assign(target: Expr(.variable(result), type: result.type, position: at), value: Expr(.structInit(types.decoder, [reader(key), writer(key), reader(date), writer(date)]), type: result.type, position: at), position: at),
        ], result: result), type: result.type, position: at)
    }

    func decoderMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        let setting = try decoderSetting(name, base: base, at: at)
        guard resolvingAssignmentTarget, coderSettingTarget == at else {
            throw failure(.unsupportedMember, at: at, item: "reading JSONDecoder.\(name)", alternative: "set keyDecodingStrategy or dateDecodingStrategy with =, and call decode(_:from:)")
        }
        return setting
    }

    private func decoderSetting(_ name: String, base: Expr, at: Int32) throws -> Expr {
        let types = json
        switch name {
        case "keyDecodingStrategy":
            return Expr(.closureCall(Expr(.field(base, 0), type: types.decoder.fields[0].type, position: at), []), type: .enumeration(types.keyStrategy), position: at)
        case "dateDecodingStrategy":
            return Expr(.closureCall(Expr(.field(base, 2), type: types.decoder.fields[2].type, position: at), []), type: .enumeration(types.dateStrategy), position: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "JSONDecoder.\(name)", alternative: "set keyDecodingStrategy or dateDecodingStrategy, and call decode(_:from:)")
        }
    }

    func decoderStrategyWrite(_ place: Expr, operatorName: String, value: FoldedExpr, at: Int32) throws -> Stmt? {
        guard case .closureCall(let reader, let arguments) = place.kind, arguments.isEmpty, case .field(let base, let index) = reader.kind,
              isJSONDecoder(base.type), index == 0 || index == 2 else {
            return nil
        }
        guard operatorName == "=" else {
            throw failure(.typeMismatch, at: at, item: "'\(operatorName)' on a decoding strategy")
        }
        try requireConfigurableCoder(base, named: "JSONDecoder", at: at)
        try requireWrittenOutSetting(value, named: "JSONDecoder")
        let strategyType = place.type
        let newValue = try coerceResolved(try resolveFolded(value, expected: strategyType), to: strategyType, at: value.position(using: self))
        let writer = Expr(.field(base, index + 1), type: json.decoder.fields[index + 1].type, position: at)
        return .expression(Expr(.closureCall(writer, [newValue]), type: .void, position: at))
    }

    func decoderMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr {
        guard name == "decode" else {
            throw failure(.unsupportedMember, at: at, item: "JSONDecoder.\(name)", alternative: jsonAlternative)
        }
        guard callArguments.items.count == 2, callArguments.items[0].label == nil, callArguments.items[1].label == "from" else {
            throw failure(.wrongArguments, at: at, item: "decode(\(labelList(callArguments)))", alternative: jsonAlternative)
        }
        let target = try decodedType(callArguments.items[0].value)
        guard let schema = decodingSchema(target) else {
            throw failure(.unsupportedType, at: callArguments.items[0].position, item: "decoding \(solver.describe(target))", alternative: jsonAlternative)
        }
        guard isCoveredByTry else {
            throw failure(.unhandledError, at: at, item: "call to decode can throw but is not marked with try", alternative: "write try decoder.decode(...), or try? to ignore errors")
        }
        try requireErrorHandled(at: at)
        let types = json
        let held = Variable(name: "", isMutable: false, type: base.type, owner: currentFunction)
        let heldRead = Expr(.variable(held), type: base.type, position: at)
        let data = try coerce(try expression(callArguments.items[1].value, expected: dataType), to: dataType, syntax: callArguments.items[1].value)
        let reader = TapeReader(resolver: self, types: types, owner: currentFunction, at: at)
        let keyIndex = reader.relabeled(try decoderSetting("keyDecodingStrategy", base: heldRead, at: at), as: .int)
        let dateIndex = reader.relabeled(try decoderSetting("dateDecodingStrategy", base: heldRead, at: at), as: .int)
        let outcome = Variable(name: "", isMutable: false, type: .structure(types.outcome), owner: currentFunction)
        let outcomeRead = Expr(.variable(outcome), type: outcome.type, position: at)
        let savedTape = Variable(name: "", isMutable: false, type: types.tape.type, owner: currentFunction)
        let savedCursor = Variable(name: "", isMutable: false, type: .int, owner: currentFunction)
        let result = Variable(name: "", isMutable: true, type: target, owner: currentFunction)
        let call = library(.jsonDecode, [data, Expr(.stringLiteral(schema), type: .string, position: at), keyIndex, dateIndex], outcome.type, at: at)
        let status = Expr(.field(outcomeRead, 0), type: .int, position: at)
        let description = Expr(.field(outcomeRead, 2), type: .string, position: at)
        let failed = Expr(.comparison(.notEqual, status, reader.integer(0)), type: .bool, position: at)
        let throwing = decodingErrorCaseNames.indices.map { index -> SwitchCase in
            let error = Expr(.enumCase(types.decodingError, index, [description]), type: .enumeration(types.decodingError), position: at)
            let boxed = Expr(.enumCase(anyError, errorCaseIndex(of: .enumeration(types.decodingError)) ?? 0, [error]), type: anyErrorType, position: at)
            return SwitchCase(patterns: [.value(reader.integer(index + 1))], guardCondition: nil, body: [.throwError(storeError(boxed, at: at))])
        }
        let tapeRead = Expr(.variable(types.tape), type: types.tape.type, position: at)
        let cursorRead = Expr(.variable(types.cursor), type: .int, position: at)
        usesJSONTape = true
        return Expr(.viewStatements([.declare(held, base)] + decodeStatements(call, into: outcome, at: at) + [
            .ifElse([.boolean(failed)], then: [.switchOver(status, throwing + [SwitchCase(patterns: [.wildcard], guardCondition: nil, body: [.throwError(storeError(Expr(.enumCase(anyError, errorCaseIndex(of: .enumeration(types.decodingError)) ?? 0, [Expr(.enumCase(types.decodingError, 3, [description]), type: .enumeration(types.decodingError), position: at)]), type: anyErrorType, position: at), at: at))])], target: JumpTarget())], otherwise: []),
            .declare(savedTape, tapeRead),
            .declare(savedCursor, cursorRead),
            .assign(target: tapeRead, value: Expr(.field(outcomeRead, 1), type: types.tape.type, position: at), position: at),
            .assign(target: cursorRead, value: reader.integer(0), position: at),
            .assign(target: Expr(.variable(result), type: target, position: at), value: reader.value(target), position: at),
            .assign(target: tapeRead, value: Expr(.variable(savedTape), type: savedTape.type, position: at), position: at),
            .assign(target: cursorRead, value: Expr(.variable(savedCursor), type: .int, position: at), position: at),
        ], result: result), type: target, position: at)
    }

    private func decodeStatements(_ call: Expr, into outcome: Variable, at: Int32) -> [Stmt] {
        guard currentFunction.isAsync, case .builtin(.library(.jsonDecode), let arguments) = call.kind else { return [.declare(outcome, call)] }
        let job = Variable(name: "", isMutable: false, type: .int, owner: currentFunction)
        let resumed = Variable(name: "", isMutable: false, type: .bool, owner: currentFunction)
        return [
            .declare(job, library(.jsonDecodeStart, arguments, .int, at: at)),
            .declare(resumed, Expr(.builtin(.taskSleep, [integerConstant(0, at: at)]), type: .bool, position: at)),
            .declare(outcome, library(.jsonDecodeFinish, [Expr(.variable(job), type: .int, position: at)], outcome.type, at: at)),
        ]
    }

    private func decodedType(_ syntax: ExprSyntax) throws -> TypeRef {
        guard let member = syntax.as(MemberAccessExprSyntax.self), member.declName.baseName.text == "self", let base = member.base else {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "decoded type \(text(of: syntax))", alternative: "write the type followed by .self, as in [Post].self")
        }
        return try typeOfTypeExpression(base)
    }

    func typeOfTypeExpression(_ syntax: ExprSyntax) throws -> TypeRef {
        if let array = syntax.as(ArrayExprSyntax.self), array.elements.count == 1, let element = array.elements.first {
            return .array(try typeOfTypeExpression(element.expression))
        }
        if let dictionary = syntax.as(DictionaryExprSyntax.self), case .elements(let elements) = dictionary.content, elements.count == 1, let pair = elements.first {
            let key = try typeOfTypeExpression(pair.key)
            let value = try typeOfTypeExpression(pair.value)
            guard solver.shallow(key) == .string else {
                throw failure(.unsupportedType, at: position(of: pair.key), item: "dictionary keyed by \(solver.describe(key)) in JSON", alternative: "decode [String: Value]")
            }
            return .sequence(.dictionary, .structure(keyValuePair(key: key, value: value)))
        }
        if let optional = syntax.as(OptionalChainingExprSyntax.self) {
            return .optional(try typeOfTypeExpression(optional.expression))
        }
        if let specialization = syntax.as(GenericSpecializationExprSyntax.self), let name = specialization.expression.as(DeclReferenceExprSyntax.self)?.baseName.text,
           genericDeclarations[name] != nil {
            return try specializedType(name, specialization.genericArgumentClause, at: position(of: syntax))
        }
        if let typeExpression = syntax.as(TypeExprSyntax.self) {
            return try resolveType(typeExpression.type)
        }
        if let reference = syntax.as(DeclReferenceExprSyntax.self) {
            return try resolveType(TypeSyntax(IdentifierTypeSyntax(name: reference.baseName)))
        }
        if let member = syntax.as(MemberAccessExprSyntax.self), let base = member.base {
            let owner = try typeOfTypeExpression(base)
            if let nested = nestedType(member.declName.baseName.text, in: owner) { return nested }
        }
        throw failure(.unsupportedSyntax, at: position(of: syntax), item: "decoded type \(text(of: syntax))", alternative: "write the type followed by .self, as in [Post].self")
    }

    func isURLStructure(_ structure: StructDecl) -> Bool {
        foundationNetwork.map { structure === $0.url } == true
    }

    func decodingSchema(_ root: TypeRef) -> String? {
        codingSchema(root, .decoding)
    }

    private func structurePlan(_ structure: StructDecl, _ direction: CodingDirection) -> (fields: [(field: Int, key: String)], order: [Int])? {
        let identity = ObjectIdentifier(structure)
        switch direction {
        case .decoding:
            return decodablePlans[identity].map { ($0.decodedFields, $0.decodeOrder) }
        case .encoding:
            return encodablePlans[identity].map { ($0.encodedFields, Array($0.encodedFields.indices)) }
        }
    }

    private func enumerationPlan(_ enumeration: EnumDecl, _ direction: CodingDirection) -> DecodableEnumPlan? {
        let identity = ObjectIdentifier(enumeration)
        let declared = switch direction {
        case .decoding: decodableEnumDeclarations.contains { $0.0 === enumeration }
        case .encoding: encodableEnumDeclarations.contains { $0.0 === enumeration }
        }
        return declared ? decodableEnumPlans[identity] : nil
    }

    private func staticNesting(of root: TypeRef) -> Int {
        let unbounded = Int.max
        var known: [ObjectIdentifier: Int] = [:]
        var visiting: Set<ObjectIdentifier> = []
        func nesting(_ type: TypeRef) -> Int {
            switch solver.shallow(type) {
            case .optional(let wrapped):
                return nesting(wrapped)
            case .array(let element):
                let inner = nesting(element)
                return inner == unbounded ? unbounded : inner + 1
            case .sequence(.dictionary, let pairType):
                guard case .structure(let pair) = solver.shallow(pairType), pair.fields.count == 2 else { return 0 }
                let inner = nesting(pair.fields[1].type)
                return inner == unbounded ? unbounded : inner + 1
            case .structure(let structure) where !isURLStructure(structure):
                let identity = ObjectIdentifier(structure)
                if let depth = known[identity] { return depth }
                guard visiting.insert(identity).inserted else { return unbounded }
                let fields = encodablePlans[identity]?.encodedFields.map { structure.fields[$0.field].type } ?? []
                let deepest = fields.reduce(0) { max($0, nesting($1)) }
                let depth = deepest == unbounded ? unbounded : deepest + 1
                visiting.remove(identity)
                known[identity] = depth
                return depth
            default:
                return 0
            }
        }
        return nesting(root)
    }

    func conformsToCoding(_ type: TypeRef, _ direction: CodingDirection) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .date, .uuid:
            return true
        case .optional(let wrapped), .array(let wrapped):
            return conformsToCoding(wrapped, direction)
        case .sequence(.dictionary, let pairType):
            guard case .structure(let pair) = solver.shallow(pairType), pair.fields.count == 2, solver.shallow(pair.fields[0].type) == .string else { return false }
            return conformsToCoding(pair.fields[1].type, direction)
        case .structure(let structure) where isURLStructure(structure):
            return true
        case .structure(let structure):
            let declarations = direction == .decoding ? decodableStructDeclarations : encodableStructDeclarations
            return declarations.contains { $0.0 === structure }
        case .enumeration(let enumeration):
            let declarations = direction == .decoding ? decodableEnumDeclarations : encodableEnumDeclarations
            return declarations.contains { $0.0 === enumeration }
        default:
            return false
        }
    }

    func codingSchema(_ root: TypeRef, _ direction: CodingDirection) -> String? {
        var nominals: [ObjectIdentifier: Int] = [:]
        var entries: [[String: Any]] = []
        func reference(_ type: TypeRef) -> String? {
            switch solver.shallow(type) {
            case .int: return "i"
            case .double: return "d"
            case .bool: return "b"
            case .string: return "s"
            case .date: return "t"
            case .uuid: return "u"
            case .optional(let wrapped): return reference(wrapped).map { "o" + $0 }
            case .array(let element): return reference(element).map { "a" + $0 }
            case .sequence(.dictionary, let pairType):
                guard case .structure(let pair) = solver.shallow(pairType), pair.fields.count == 2, solver.shallow(pair.fields[0].type) == .string else { return nil }
                return reference(pair.fields[1].type).map { "m" + $0 }
            case .structure(let structure) where isURLStructure(structure):
                return "r"
            case .structure(let structure):
                let identity = ObjectIdentifier(structure)
                if let index = nominals[identity] { return "n\(index)" }
                guard let plan = structurePlan(structure, direction) else { return nil }
                let index = entries.count
                nominals[identity] = index
                entries.append([:])
                var fields: [[String: Any]] = []
                for coded in plan.fields {
                    guard let fieldReference = reference(structure.fields[coded.field].type) else { return nil }
                    fields.append(["key": coded.key, "type": fieldReference])
                }
                entries[index] = ["kind": "s", "fields": fields, "order": plan.order]
                return "n\(index)"
            case .enumeration(let enumeration):
                let identity = ObjectIdentifier(enumeration)
                if let index = nominals[identity] { return "n\(index)" }
                guard let plan = enumerationPlan(enumeration, direction) else { return nil }
                let index = entries.count
                nominals[identity] = index
                let strings = plan.rawValues.compactMap { value -> String? in if case .string(let text) = value { return text } else { return nil } }
                let integers = plan.rawValues.compactMap { value -> Int? in if case .integer(let number) = value { return number } else { return nil } }
                entries.append(strings.count == plan.rawValues.count ? ["kind": "e", "strings": strings] : ["kind": "e", "integers": integers])
                return "n\(index)"
            default:
                return nil
            }
        }
        guard let rootReference = reference(root) else { return nil }
        var schema: [String: Any] = ["root": rootReference, "types": entries]
        if direction == .encoding {
            schema["nesting"] = staticNesting(of: root)
        }
        guard let encoded = try? JSONSerialization.data(withJSONObject: schema, options: [.sortedKeys]) else {
            return nil
        }
        return String(decoding: encoded, as: UTF8.self)
    }

    func registerDecodableStruct(_ structure: StructDecl, at position: Int32) {
        decodableStructDeclarations.append((structure, position))
    }

    func registerEncodableStruct(_ structure: StructDecl, at position: Int32) {
        encodableStructDeclarations.append((structure, position))
    }

    func registerDecodableEnum(_ enumeration: EnumDecl, at position: Int32) {
        decodableEnumDeclarations.append((enumeration, position))
    }

    func registerEncodableEnum(_ enumeration: EnumDecl, at position: Int32) {
        encodableEnumDeclarations.append((enumeration, position))
    }

    func registerCodingKeyEnum(_ enumeration: EnumDecl, at position: Int32) {
        codingKeyEnumDeclarations.append((enumeration, position))
    }

    private func uniqueDeclarations<Declaration: AnyObject>(_ lists: [[(Declaration, Int32)]]) -> [(Declaration, Int32)] {
        var seen: Set<ObjectIdentifier> = []
        return lists.joined().filter { seen.insert(ObjectIdentifier($0.0)).inserted }
    }

    func checkCodableConformances() {
        for (enumeration, at) in uniqueDeclarations([codingKeyEnumDeclarations, decodableEnumDeclarations, encodableEnumDeclarations]) {
            checkCodableEnum(enumeration, at: at)
        }
        let decodable = Set(decodableStructDeclarations.map { ObjectIdentifier($0.0) })
        let encodable = Set(encodableStructDeclarations.map { ObjectIdentifier($0.0) })
        for (structure, at) in uniqueDeclarations([decodableStructDeclarations, encodableStructDeclarations]) {
            let identity = ObjectIdentifier(structure)
            checkCodableStruct(structure, at: at, decodable: decodable.contains(identity), encodable: encodable.contains(identity))
        }
        for (structure, at) in decodableStructDeclarations where decodablePlans[ObjectIdentifier(structure)] != nil {
            let function = FunctionDecl(name: "decode \(structure.name)", position: at)
            function.result = .structure(structure)
            allFunctions.append(function)
            decodeFunctions[ObjectIdentifier(structure)] = function
        }
        var reported: Set<String> = []
        let fieldChecks = CodableFieldChecks(resolver: self)
        for (structure, at) in decodableStructDeclarations {
            guard let plan = decodablePlans[ObjectIdentifier(structure)], let function = decodeFunctions[ObjectIdentifier(structure)] else { continue }
            for decoded in plan.decodedFields where !fieldChecks.isCodable(structure.fields[decoded.field].type, .decoding) {
                reportUncodableField(structure, decoded.field, at: at, reported: &reported)
            }
            let reader = TapeReader(resolver: self, types: json, owner: function, at: at)
            let decodedIndexes = Set(plan.decodedFields.map(\.field))
            let values = structure.fields.enumerated().map { index, field -> Expr in
                decodedIndexes.contains(index) ? reader.value(field.type) : Expr(.fieldDefault(field), type: field.type, position: at)
            }
            function.body = [.returnValue(Expr(.structInit(structure, values), type: .structure(structure), position: at), position: at)]
        }
        for (structure, at) in encodableStructDeclarations {
            guard let plan = encodablePlans[ObjectIdentifier(structure)] else { continue }
            let isOnlyEncodable = !decodableStructDeclarations.contains { $0.0 === structure }
            for encoded in plan.encodedFields where !fieldChecks.isCodable(structure.fields[encoded.field].type, .encoding) {
                let type = structure.fields[encoded.field].type
                if isOnlyEncodable, swiftEncodes(type) { continue }
                reportUncodableField(structure, encoded.field, at: at, reported: &reported)
            }
        }
        if !encodableStructDeclarations.isEmpty {
            makeEncodeFunctions()
        }
    }

    func swiftEncodes(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .bool, .string, .date, .uuid:
            return true
        case .optional(let wrapped), .array(let wrapped):
            return swiftEncodes(wrapped)
        case .sequence(.dictionary, let pairType):
            guard case .structure(let pair) = solver.shallow(pairType), pair.fields.count == 2 else { return false }
            return swiftEncodes(pair.fields[0].type) && swiftEncodes(pair.fields[1].type)
        case .structure(let structure):
            return isURLStructure(structure) || isData(type) || encodableStructDeclarations.contains { $0.0 === structure }
        case .enumeration(let enumeration):
            return encodableEnumDeclarations.contains { $0.0 === enumeration }
        default:
            return false
        }
    }

    private func reportUncodableField(_ structure: StructDecl, _ index: Int, at: Int32, reported: inout Set<String>) {
        let field = structure.fields[index]
        guard reported.insert("\(structure.name) \(index)").inserted else { return }
        report(
            .unsupportedType, at: at,
            item: "field \(field.name) of type \(solver.describe(field.type)) in a Codable type",
            alternative: "use Int, Double, Bool, String, Date, UUID, URL, optionals, arrays, [String: Value], and Codable structs and raw value enums"
        )
    }

    private func checkCodableEnum(_ enumeration: EnumDecl, at: Int32) {
        let identity = ObjectIdentifier(enumeration)
        let isCodingKeys = codingKeyEnums.contains(identity)
        guard let rawType = isCodingKeys && enumRawTypes[identity] != .string ? .string : enumRawTypes[identity], !enumeration.hasPayloads, let syntax = nominalDeclarations[identity]?.as(EnumDeclSyntax.self) else {
            let isOnlyEncodable = !isCodingKeys && !decodableEnumDeclarations.contains { $0.0 === enumeration }
            if isOnlyEncodable { return }
            report(.unsupportedSyntax, at: at, item: "Codable enum \(enumeration.name) without a String or Int raw type", alternative: codingAlternative)
            return
        }
        rejectHandWrittenCoding(syntax.memberBlock, name: enumeration.name)
        var values: [RawValue] = []
        var next: Int? = 0
        let reported = diagnostics.count
        for member in syntax.memberBlock.members {
            guard let cases = member.decl.as(EnumCaseDeclSyntax.self) else { continue }
            for element in cases.elements {
                let value = rawValue(of: element, type: rawType, next: next, at: position(of: element)) ?? .string(unbacktickedCaseName(element.name.text))
                if case .integer(let number) = value {
                    next = number == Int.max ? nil : number + 1
                }
                values.append(value)
            }
        }
        diagnostics.removeSubrange(reported...)
        decodableEnumPlans[identity] = DecodableEnumPlan(rawValues: values)
    }

    private func rejectHandWrittenCoding(_ block: MemberBlockSyntax, name: String) {
        for member in block.members {
            if let initializer = member.decl.as(InitializerDeclSyntax.self), initializer.signature.parameterClause.parameters.first?.firstName.text == "from" {
                report(.unsupportedSyntax, at: position(of: initializer), item: "a hand-written init(from:) in \(name)", alternative: codingAlternative)
            }
            if let function = member.decl.as(FunctionDeclSyntax.self), function.name.text == "encode", function.signature.parameterClause.parameters.first?.firstName.text == "to" {
                report(.unsupportedSyntax, at: position(of: function), item: "a hand-written encode(to:) in \(name)", alternative: codingAlternative)
            }
        }
    }

    private func checkCodableStruct(_ structure: StructDecl, at: Int32, decodable: Bool, encodable: Bool) {
        let identity = ObjectIdentifier(structure)
        if archetypes.contains(identity) {
            if decodable {
                decodablePlans[identity] = DecodablePlan(decodedFields: [], decodeOrder: [])
            }
            if encodable {
                encodablePlans[identity] = EncodablePlan(encodedFields: [])
            }
            return
        }
        guard let syntax = nominalDeclarations[identity]?.as(StructDeclSyntax.self) else { return }
        rejectHandWrittenCoding(syntax.memberBlock, name: structure.name)
        if let field = structure.fields.first(where: \.isStateBox) {
            report(.unsupportedSyntax, at: at, item: "property wrapper on \(field.name) in a Codable type", alternative: codingAlternative)
            return
        }
        var keys: [(name: String, key: String)] = structure.fields.map { ($0.name, unbacktickedCaseName($0.name)) }
        if case .enumeration(let codingKeys)? = nestedTypes[identity]?["CodingKeys"] {
            guard let plan = decodableEnumPlans[ObjectIdentifier(codingKeys)], codingKeyEnums.contains(ObjectIdentifier(codingKeys)) else {
                report(.unsupportedSyntax, at: at, item: "CodingKeys of \(structure.name) that is not enum CodingKeys: String, CodingKey", alternative: codingAlternative)
                return
            }
            keys = zip(codingKeys.cases, plan.rawValues).map { enumCase, raw in
                let name = structure.fields.first { unbacktickedCaseName($0.name) == unbacktickedCaseName(enumCase.name) }?.name ?? enumCase.name
                if case .string(let text) = raw { return (name, text) }
                return (name, unbacktickedCaseName(enumCase.name))
            }
            for key in keys where !structure.fields.contains(where: { $0.name == key.name }) {
                report(.typeMismatch, at: at, item: "CodingKeys case \(key.name) does not match a stored property of \(structure.name)")
                return
            }
            if decodable {
                for field in structure.fields where !field.hasDefault && !keys.contains(where: { $0.name == field.name }) {
                    report(.typeMismatch, at: at, item: "stored property \(field.name) of \(structure.name) has no default and is not in CodingKeys, so Swift cannot synthesize Decodable")
                    return
                }
            }
        }
        if decodable {
            var decoded: [(field: Int, key: String)] = []
            for (index, field) in structure.fields.enumerated() {
                guard let key = keys.first(where: { $0.name == field.name })?.key, field.isMutable || !field.hasDefault else { continue }
                decoded.append((index, key))
            }
            let order = keys.compactMap { key in decoded.firstIndex { structure.fields[$0.field].name == key.name } }
            decodablePlans[identity] = DecodablePlan(decodedFields: decoded, decodeOrder: order)
        }
        if encodable {
            let encoded = keys.compactMap { key in structure.fields.firstIndex { $0.name == key.name }.map { (field: $0, key: key.key) } }
            encodablePlans[identity] = EncodablePlan(encodedFields: encoded)
        }
    }

    func finishJSON() {
        guard let foundationJSON, usesJSONTape else { return }
        main.body = [
            .declare(foundationJSON.tape, Expr(.arrayLiteral([]), type: foundationJSON.tape.type, position: 0)),
            .declare(foundationJSON.cursor, Expr(.integerLiteral(0, 0), type: .int, position: 0)),
        ] + main.body
    }

    func decodingErrorDescription(_ value: Expr, at: Int32) -> Expr {
        let result = Variable(name: "", isMutable: true, type: .string, owner: currentFunction)
        let cases = json.decodingError.cases.map { errorCase -> SwitchCase in
            let payload = Variable(name: "", isMutable: false, type: .string, owner: currentFunction)
            return SwitchCase(
                patterns: [.enumCase(errorCase.index, [.binding(payload)])],
                guardCondition: nil,
                body: [.assign(target: Expr(.variable(result), type: .string, position: at), value: Expr(.variable(payload), type: .string, position: at), position: at)]
            )
        }
        return Expr(.viewStatements([.switchOver(value, cases, target: JumpTarget())], result: result), type: .string, position: at)
    }
}
