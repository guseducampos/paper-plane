import EngineDiagnostics
import EngineIR
import Foundation
import SwiftSyntax

let networkTypeNames: Set<String> = ["URL", "URLRequest", "URLResponse", "HTTPURLResponse", "URLSession", "URLError", "URLQueryItem", "URLComponents"]
let fetchAlternative = "fetch with let (data, response) = try await URLSession.shared.data(from: url) or data(for: request), from a host the program is allowed to reach"

final class FoundationNetworkTypes {
    let url: StructDecl
    let queryItem: StructDecl
    let components: StructDecl
    let request: StructDecl
    let response: StructDecl
    let httpResponse: StructDecl
    let session: StructDecl
    let errorCode: EnumDecl
    let error: StructDecl
    let fetched: StructDecl
    let outcome: StructDecl

    init(data: StructDecl) {
        url = StructDecl(name: "URL")
        url.fields = [StructField(name: "absoluteString", isMutable: false, type: .string, hasDefault: false)]
        queryItem = StructDecl(name: "URLQueryItem")
        queryItem.fields = [
            StructField(name: "name", isMutable: true, type: .string, hasDefault: false),
            StructField(name: "value", isMutable: true, type: .optional(.string), hasDefault: false),
        ]
        components = StructDecl(name: "URLComponents")
        components.fields = [
            StructField(name: "scheme", isMutable: true, type: .optional(.string), hasDefault: false),
            StructField(name: "host", isMutable: true, type: .optional(.string), hasDefault: false),
            StructField(name: "path", isMutable: true, type: .string, hasDefault: false),
            StructField(name: "queryItems", isMutable: true, type: .optional(.array(.structure(queryItem))), hasDefault: false),
        ]
        request = StructDecl(name: "URLRequest")
        request.fields = [
            StructField(name: "url", isMutable: true, type: .optional(.structure(url)), hasDefault: false),
            StructField(name: "httpMethod", isMutable: true, type: .optional(.string), hasDefault: false),
            StructField(name: "httpBody", isMutable: true, type: .optional(.structure(data)), hasDefault: false),
            StructField(name: " headers", isMutable: true, type: .array(.string), hasDefault: false),
        ]
        response = StructDecl(name: "URLResponse")
        response.fields = [
            StructField(name: " statusCode", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "url", isMutable: false, type: .optional(.structure(url)), hasDefault: false),
        ]
        httpResponse = StructDecl(name: "HTTPURLResponse")
        httpResponse.fields = [
            StructField(name: "statusCode", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "url", isMutable: false, type: .optional(.structure(url)), hasDefault: false),
        ]
        session = StructDecl(name: "URLSession")
        session.fields = []
        errorCode = EnumDecl(name: "URLError.Code")
        errorCode.cases = urlErrorCodeNames.enumerated().map { EnumCaseDecl(name: $0.element, index: $0.offset, payload: []) }
        error = StructDecl(name: "URLError")
        error.fields = [
            StructField(name: "code", isMutable: false, type: .enumeration(errorCode), hasDefault: false),
            StructField(name: " description", isMutable: false, type: .string, hasDefault: false),
        ]
        fetched = StructDecl(name: "(Data, URLResponse)")
        fetched.fields = [
            StructField(name: "0", isMutable: false, type: .structure(data), hasDefault: false),
            StructField(name: "1", isMutable: false, type: .structure(response), hasDefault: false),
        ]
        outcome = StructDecl(name: " FetchOutcome")
        outcome.fields = [
            StructField(name: "code", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "status", isMutable: false, type: .int, hasDefault: false),
            StructField(name: "body", isMutable: false, type: .array(.int), hasDefault: false),
            StructField(name: "url", isMutable: false, type: .string, hasDefault: false),
            StructField(name: "description", isMutable: false, type: .string, hasDefault: false),
        ]
    }
}

extension Resolver {
    var network: FoundationNetworkTypes {
        if let foundationNetwork { return foundationNetwork }
        let made = FoundationNetworkTypes(data: json.data)
        for structure in [made.url, made.queryItem, made.components, made.request, made.response, made.httpResponse, made.session, made.error, made.fetched, made.outcome] {
            members[ObjectIdentifier(structure)] = NominalMembers()
        }
        members[ObjectIdentifier(made.errorCode)] = NominalMembers()
        equatableDeclarations[ObjectIdentifier(made.url)] = EquatableDeclaration(position: 0, requiresHashable: true)
        nestedTypes[ObjectIdentifier(made.error), default: [:]]["Code"] = .enumeration(made.errorCode)
        foundationNetwork = made
        registerErrorType(.structure(made.error))
        return made
    }

    func isFoundationNetworkName(_ name: String) -> Bool {
        importsSwiftUI && networkTypeNames.contains(name) && structs[name] == nil && enums[name] == nil && lookup(name) == nil
    }

    func foundationNetworkType(named name: String) -> TypeRef? {
        guard isFoundationNetworkName(name) else { return nil }
        let types = network
        switch name {
        case "URL": return .structure(types.url)
        case "URLRequest": return .structure(types.request)
        case "URLResponse": return .structure(types.response)
        case "HTTPURLResponse": return .structure(types.httpResponse)
        case "URLSession": return .structure(types.session)
        case "URLQueryItem": return .structure(types.queryItem)
        case "URLComponents": return .structure(types.components)
        default: return .structure(types.error)
        }
    }

    private func isNetworkStructure(_ type: TypeRef, _ pick: (FoundationNetworkTypes) -> StructDecl) -> Bool {
        guard let foundationNetwork, case .structure(let structure) = solver.shallow(type) else { return false }
        return structure === pick(foundationNetwork)
    }

    func isURLError(_ type: TypeRef) -> Bool {
        isNetworkStructure(type) { $0.error }
    }

    func isFetchResult(_ type: TypeRef) -> Bool {
        isNetworkStructure(type) { $0.fetched }
    }

    private var urlType: TypeRef {
        .structure(network.url)
    }

    private func urlValue(_ text: Expr, at: Int32) -> Expr {
        Expr(.structInit(network.url, [text]), type: urlType, position: at)
    }

    private func absoluteString(_ url: Expr, at: Int32) -> Expr {
        Expr(.field(url, 0), type: .string, position: at)
    }

    private func argument(_ item: CallArgument, _ type: TypeRef) throws -> Expr {
        try coerce(try expression(item.value, expected: type), to: type, syntax: item.value)
    }

    func foundationNetworkCall(_ name: String, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard isFoundationNetworkName(name) else { return nil }
        let types = network
        let labels = callArguments.items.map(\.label)
        switch (name, labels) {
        case ("URL", ["string"]):
            let text = try argument(callArguments.items[0], .string)
            let parsed = library(.urlParse, [text], .optional(.string), at: at)
            let reader = Variable(name: "", isMutable: false, type: .optional(.string), owner: currentFunction)
            let unwrapped = Variable(name: "", isMutable: false, type: .string, owner: currentFunction)
            let result = Variable(name: "", isMutable: true, type: .optional(urlType), owner: currentFunction)
            return Expr(.viewStatements([
                .declare(reader, parsed),
                .assign(target: Expr(.variable(result), type: result.type, position: at), value: Expr(.nilLiteral, type: result.type, position: at), position: at),
                .ifElse([.optionalBinding(unwrapped, Expr(.variable(reader), type: reader.type, position: at))], then: [
                    .assign(target: Expr(.variable(result), type: result.type, position: at), value: Expr(.optionalWrap(urlValue(Expr(.variable(unwrapped), type: .string, position: at), at: at)), type: result.type, position: at), position: at),
                ], otherwise: []),
            ], result: result), type: result.type, position: at)
        case ("URLRequest", ["url"]):
            let url = try argument(callArguments.items[0], urlType)
            let method = Expr(.optionalWrap(Expr(.stringLiteral("GET"), type: .string, position: at)), type: .optional(.string), position: at)
            return Expr(.structInit(types.request, [
                Expr(.optionalWrap(url), type: .optional(urlType), position: at),
                method,
                Expr(.nilLiteral, type: .optional(dataType), position: at),
                Expr(.arrayLiteral([]), type: .array(.string), position: at),
            ]), type: .structure(types.request), position: at)
        case ("URLQueryItem", ["name", "value"]):
            let itemName = try argument(callArguments.items[0], .string)
            let value = try argument(callArguments.items[1], .optional(.string))
            return Expr(.structInit(types.queryItem, [itemName, value]), type: .structure(types.queryItem), position: at)
        case ("URLComponents", []):
            return componentsValue(scheme: nil, host: nil, path: "", at: at)
        case ("URLComponents", ["string"]):
            return try parsedComponents(callArguments.items[0], at: at)
        case ("URLComponents", _):
            throw failure(.unsupportedMember, at: at, item: "URLComponents(\(labelList(callArguments)))", alternative: componentsAlternative)
        case ("URLError", [nil]):
            let code = try argument(callArguments.items[0], .enumeration(types.errorCode))
            let held = Variable(name: "", isMutable: false, type: code.type, owner: currentFunction)
            let heldRead = Expr(.variable(held), type: held.type, position: at)
            let description = library(.urlErrorDescription, [retypedValue(heldRead, as: .int, at: at)], .string, at: at)
            let result = Variable(name: "", isMutable: true, type: .structure(types.error), owner: currentFunction)
            return Expr(.viewStatements([
                .declare(held, code),
                .assign(target: Expr(.variable(result), type: result.type, position: at), value: Expr(.structInit(types.error, [heldRead, description]), type: result.type, position: at), position: at),
            ], result: result), type: result.type, position: at)
        case ("URL", _):
            throw failure(.unsupportedMember, at: at, item: "URL(\(labelList(callArguments)))", alternative: "write URL(string: \"https://...\"); programs have no file URLs")
        case ("URLSession", _):
            throw failure(.unsupportedMember, at: at, item: "URLSession(\(labelList(callArguments)))", alternative: "use URLSession.shared; the host decides how requests are sent")
        default:
            throw failure(.unsupportedMember, at: at, item: "\(name)(\(labelList(callArguments)))", alternative: fetchAlternative)
        }
    }

    private func retypedValue(_ value: Expr, as type: TypeRef, at: Int32) -> Expr {
        let result = Variable(name: "", isMutable: true, type: value.type, owner: currentFunction)
        return Expr(.viewStatements([.assign(target: Expr(.variable(result), type: result.type, position: at), value: value, position: at)], result: result), type: type, position: at)
    }

    func networkStaticMember(_ typeName: String, _ name: String, at: Int32) throws -> Expr? {
        guard isFoundationNetworkName(typeName) else { return nil }
        switch (typeName, name) {
        case ("URLSession", "shared"):
            return Expr(.structInit(network.session, []), type: .structure(network.session), position: at)
        case ("URLSession", _):
            throw failure(.unsupportedMember, at: at, item: "URLSession.\(name)", alternative: "use URLSession.shared")
        default:
            return nil
        }
    }

    func networkMember(_ name: String, base: Expr, at: Int32) throws -> Expr? {
        guard let foundationNetwork, case .structure(let structure) = solver.shallow(base.type) else { return nil }
        if structure === foundationNetwork.url {
            switch name {
            case "absoluteString": return absoluteString(base, at: at)
            case "host": return library(.urlHost, [absoluteString(base, at: at)], .optional(.string), at: at)
            default: throw failure(.unsupportedMember, at: at, item: "URL.\(name)", alternative: "use absoluteString, host, appending(path:) or appending(queryItems:)")
            }
        }
        if structure === foundationNetwork.components {
            return try componentsMember(name, base: base, at: at)
        }
        if structure === foundationNetwork.response, name == "statusCode" {
            throw failure(.unknownName, at: at, item: "URLResponse.statusCode", alternative: "cast it first, as in (response as? HTTPURLResponse)?.statusCode")
        }
        if structure === foundationNetwork.session {
            throw failure(.unsupportedMember, at: at, item: "URLSession.\(name)", alternative: fetchAlternative)
        }
        if structure === foundationNetwork.error, name == "localizedDescription" {
            return Expr(.field(base, 1), type: .string, position: at)
        }
        return nil
    }

    func networkMethod(_ name: String, base: Expr, _ callArguments: CallArguments, at: Int32) throws -> Expr? {
        guard let foundationNetwork, case .structure(let structure) = solver.shallow(base.type) else { return nil }
        let labels = callArguments.items.map(\.label)
        if structure === foundationNetwork.url {
            switch (name, labels) {
            case ("appending", ["path"]):
                let path = try argument(callArguments.items[0], .string)
                return urlValue(library(.urlAppendingPath, [absoluteString(base, at: at), path], .string, at: at), at: at)
            case ("appending", ["queryItems"]):
                let items = try argument(callArguments.items[0], .array(.structure(foundationNetwork.queryItem)))
                return urlValue(library(.urlAppendingQueryItems, [absoluteString(base, at: at), items], .string, at: at), at: at)
            case ("appendingPathComponent", [nil]):
                let component = try argument(callArguments.items[0], .string)
                return urlValue(library(.urlAppendingPathComponent, [absoluteString(base, at: at), component], .string, at: at), at: at)
            case ("host", []):
                return library(.urlHostEncoded, [absoluteString(base, at: at)], .optional(.string), at: at)
            default:
                throw failure(.unsupportedMember, at: at, item: "URL.\(name)(\(labelList(callArguments)))", alternative: "use appending(path:), appending(queryItems:), appendingPathComponent(_:) or host()")
            }
        }
        if structure === foundationNetwork.request {
            guard name == "setValue", labels == [nil, "forHTTPHeaderField"] else {
                throw failure(.unsupportedMember, at: at, item: "URLRequest.\(name)(\(labelList(callArguments)))", alternative: "set httpMethod, httpBody, or headers with setValue(_:forHTTPHeaderField:)")
            }
            try requireMutable(base, at: at, item: "setValue on an immutable request")
            let value = try argument(callArguments.items[0], .optional(.string))
            let field = try argument(callArguments.items[1], .string)
            let headers = Expr(.field(base, 3), type: .array(.string), position: at)
            let changed = library(.headerSet, [headers, field, value], .array(.string), at: at)
            let done = Variable(name: "", isMutable: true, type: .void, owner: currentFunction)
            return Expr(.viewStatements([.assign(target: headers, value: changed, position: at)], result: done), type: .void, position: at)
        }
        if structure === foundationNetwork.session {
            switch (name, labels) {
            case ("data", ["from"]):
                let url = try argument(callArguments.items[0], urlType)
                let request = Expr(.structInit(foundationNetwork.request, [
                    Expr(.optionalWrap(url), type: .optional(urlType), position: at),
                    Expr(.optionalWrap(Expr(.stringLiteral("GET"), type: .string, position: at)), type: .optional(.string), position: at),
                    Expr(.nilLiteral, type: .optional(dataType), position: at),
                    Expr(.arrayLiteral([]), type: .array(.string), position: at),
                ]), type: .structure(foundationNetwork.request), position: at)
                return try fetch(request, name: "data(from:)", at: at)
            case ("data", ["for"]):
                return try fetch(try argument(callArguments.items[0], .structure(foundationNetwork.request)), name: "data(for:)", at: at)
            default:
                throw failure(.unsupportedMember, at: at, item: "URLSession.\(name)(\(labelList(callArguments)))", alternative: fetchAlternative)
            }
        }
        return nil
    }

    private func fetch(_ request: Expr, name: String, at: Int32) throws -> Expr {
        try requireAsyncContext("URLSession.\(name)", at: at)
        guard isCoveredByTry else {
            throw failure(.unhandledError, at: at, item: "call to \(name) can throw but is not marked with try", alternative: "write try await URLSession.shared.\(name)")
        }
        try requireErrorHandled(at: at)
        let types = network
        func local(_ type: TypeRef) -> Variable { Variable(name: "", isMutable: false, type: type, owner: currentFunction) }
        func read(_ variable: Variable) -> Expr { Expr(.variable(variable), type: variable.type, position: at) }
        let identifier = local(.int)
        let cancelled = local(.bool)
        let outcome = local(.structure(types.outcome))
        let result = Variable(name: "", isMutable: true, type: .structure(types.fetched), owner: currentFunction)
        let code = Expr(.field(read(outcome), 0), type: .int, position: at)
        let failed = Expr(.comparison(.notEqual, code, integerConstant(0, at: at)), type: .bool, position: at)
        let codeIndex = Expr(.arithmetic(.subtract, code, integerConstant(1, at: at)), type: .int, position: at)
        let errorValue = Expr(.structInit(types.error, [
            retypedValue(codeIndex, as: .enumeration(types.errorCode), at: at),
            Expr(.field(read(outcome), 4), type: .string, position: at),
        ]), type: .structure(types.error), position: at)
        let boxed = Expr(.enumCase(anyError, errorCaseIndex(of: .structure(types.error)) ?? 0, [errorValue]), type: anyErrorType, position: at)
        let body = dataValue(bytes: Expr(.field(read(outcome), 2), type: .array(.int), position: at), at: at)
        let responseURL = Expr(.optionalWrap(urlValue(Expr(.field(read(outcome), 3), type: .string, position: at), at: at)), type: .optional(urlType), position: at)
        let response = Expr(.structInit(types.response, [Expr(.field(read(outcome), 1), type: .int, position: at), responseURL]), type: .structure(types.response), position: at)
        usesNetwork = true
        return Expr(.viewStatements([
            .declare(identifier, library(.networkStart, [request], .int, at: at)),
            .declare(cancelled, Expr(.builtin(.taskSleep, [integerConstant(0, at: at)]), type: .bool, position: at)),
            .declare(outcome, library(.networkFinish, [read(identifier), read(cancelled)], .structure(types.outcome), at: at)),
            .ifElse([.boolean(failed)], then: [.throwError(storeError(boxed, at: at))], otherwise: []),
            .assign(target: read(result), value: Expr(.structInit(types.fetched, [body, response]), type: result.type, position: at), position: at),
        ], result: result), type: result.type, position: at)
    }

    func castExpression(_ name: String, _ left: FoldedExpr, _ right: FoldedExpr, at: Int32) throws -> Expr {
        guard case .leaf(let rightSyntax) = right, let typeSyntax = rightSyntax.as(TypeExprSyntax.self)?.type else {
            throw failure(.unsupportedSyntax, at: at, item: "\(name) without a type")
        }
        if name == "as", let target = try? resolveType(typeSyntax), mentionsProgramExistential(target) {
            return try coerceResolved(try resolveFolded(left, expected: target), to: target, at: at)
        }
        let value = try resolveFolded(left, expected: nil)
        let target = try resolveType(typeSyntax)
        if let cast = existentialCast(name, value: value, target: target, at: at) {
            return cast
        }
        if isAnyError(value.type), name == "is" || name == "as?", let index = errorCaseIndex(of: target), !isAnyError(target) {
            let resultType: TypeRef = name == "is" ? .bool : .optional(target)
            let result = Variable(name: "", isMutable: true, type: resultType, owner: currentFunction)
            let payload = Variable(name: "", isMutable: false, type: target, owner: currentFunction)
            let resultRead = Expr(.variable(result), type: resultType, position: at)
            let matched = name == "is" ? boolConstant(true, at: at) : Expr(.optionalWrap(Expr(.variable(payload), type: target, position: at)), type: resultType, position: at)
            let unmatched = name == "is" ? boolConstant(false, at: at) : Expr(.nilLiteral, type: resultType, position: at)
            return Expr(.viewStatements([
                .switchOver(value, [
                    SwitchCase(patterns: [.enumCase(index, [.binding(payload)])], guardCondition: nil, body: [.assign(target: resultRead, value: matched, position: at)]),
                    SwitchCase(patterns: [.wildcard], guardCondition: nil, body: [.assign(target: resultRead, value: unmatched, position: at)]),
                ], target: JumpTarget()),
            ], result: result), type: resultType, position: at)
        }
        if name == "as?", let foundationNetwork, isNetworkStructure(value.type, { $0.response }), isNetworkStructure(target, { $0.httpResponse }) {
            let http = Expr(.structInit(foundationNetwork.httpResponse, [
                Expr(.field(value, 0), type: .int, position: at),
                Expr(.field(value, 1), type: .optional(urlType), position: at),
            ]), type: target, position: at)
            return Expr(.optionalWrap(http), type: .optional(target), position: at)
        }
        throw failure(
            .unsupportedSyntax, at: at, item: "cast \(solver.describe(value.type)) \(name) \(solver.describe(target))",
            alternative: "the engine casts only response as? HTTPURLResponse, and error is or as? an error type"
        )
    }

    func tupleDeclaration(_ pattern: TuplePatternSyntax, initializer: ExprSyntax, isMutable: Bool, into resolved: inout [Stmt]) throws {
        let at = position(of: pattern)
        let names = pattern.elements.map { element -> String? in
            if element.label != nil { return nil }
            if let identifier = element.pattern.as(IdentifierPatternSyntax.self) { return identifier.identifier.text }
            if element.pattern.is(WildcardPatternSyntax.self) { return "_" }
            return nil
        }
        guard names.count == 2, names.allSatisfy({ $0 != nil }) else {
            throw failure(.unsupportedType, at: at, item: "tuple pattern \(text(of: pattern))", alternative: "write let (data, response) = try await URLSession.shared.data(from: url)")
        }
        let value = try expression(initializer)
        guard isFetchResult(value.type), case .structure(let structure) = solver.shallow(value.type) else {
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.unsupportedType, at: at, item: "tuple pattern \(text(of: pattern)) on \(solver.describe(value.type))", alternative: "the engine destructures only the result of URLSession.shared.data(from:) and data(for:)")
        }
        let hidden = Variable(name: "", isMutable: false, type: value.type, owner: currentFunction)
        resolved.append(.declare(hidden, value))
        for (index, name) in names.enumerated() {
            guard let name, name != "_" else { continue }
            let field = structure.fields[index]
            let variable = Variable(name: name, isMutable: isMutable, type: field.type, owner: currentFunction)
            declare(variable, at: at)
            resolved.append(.declare(variable, Expr(.field(Expr(.variable(hidden), type: hidden.type, position: at), index), type: field.type, position: at)))
        }
    }

    func recordLiteralURL(_ callArguments: CallArguments) {
        guard callArguments.items.count == 1, callArguments.items[0].label == "string",
              let literal = callArguments.items[0].value.as(StringLiteralExprSyntax.self),
              literal.segments.allSatisfy({ $0.is(StringSegmentSyntax.self) }) else {
            return
        }
        let text = literal.segments.compactMap { $0.as(StringSegmentSyntax.self)?.content.text }.joined()
        literalURLs.append(LiteralURL(text: text, offset: position(of: literal)))
    }
}

private let componentsAlternative = "write URLComponents(string: \"https://example.com/path\") with a string literal, or URLComponents() and set scheme, host, path and queryItems"

extension Resolver {
    private func componentsValue(scheme: String?, host: String?, path: String, at: Int32) -> Expr {
        let optionalString = { (text: String?) in
            text.map { Expr(.optionalWrap(Expr(.stringLiteral($0), type: .string, position: at)), type: .optional(.string), position: at) }
                ?? Expr(.nilLiteral, type: .optional(.string), position: at)
        }
        let items = TypeRef.optional(.array(.structure(network.queryItem)))
        return Expr(.structInit(network.components, [
            optionalString(scheme),
            optionalString(host),
            Expr(.stringLiteral(path), type: .string, position: at),
            Expr(.nilLiteral, type: items, position: at),
        ]), type: .structure(network.components), position: at)
    }

    private func parsedComponents(_ item: CallArgument, at: Int32) throws -> Expr {
        guard let literal = item.value.as(StringLiteralExprSyntax.self), literal.segments.allSatisfy({ $0.is(StringSegmentSyntax.self) }) else {
            throw failure(.unsupportedMember, at: item.position, item: "URLComponents(string:) with a string that is not a literal", alternative: componentsAlternative)
        }
        let text = literal.segments.compactMap { $0.as(StringSegmentSyntax.self)?.content.text }.joined()
        literalURLs.append(LiteralURL(text: text, offset: position(of: literal)))
        let type = TypeRef.optional(.structure(network.components))
        guard let parsed = URLComponents(string: text) else {
            return Expr(.nilLiteral, type: type, position: at)
        }
        guard parsed.port == nil, parsed.user == nil, parsed.password == nil, parsed.fragment == nil, parsed.query == nil else {
            throw failure(.unsupportedMember, at: item.position, item: "URLComponents(string:) with a port, user, password, query or fragment", alternative: "set queryItems after creating the components")
        }
        guard rebuiltString(of: parsed) == parsed.string else {
            throw failure(.unsupportedMember, at: item.position, item: "URLComponents(string:) with percent-encoded characters that Foundation would keep encoded", alternative: "write the characters unencoded, as in \"https://example.com/a b\", or set path after creating the components")
        }
        return Expr(.optionalWrap(componentsValue(scheme: parsed.scheme, host: parsed.host, path: parsed.path, at: at)), type: type, position: at)
    }

    private func rebuiltString(of parsed: URLComponents) -> String? {
        var rebuilt = URLComponents()
        rebuilt.scheme = parsed.scheme
        rebuilt.host = parsed.host
        rebuilt.path = parsed.path
        return rebuilt.string
    }

    private func componentsArguments(_ base: Expr, at: Int32) -> [Expr] {
        network.components.fields.indices.map { Expr(.field(base, $0), type: network.components.fields[$0].type, position: at) }
    }

    func componentsMember(_ name: String, base: Expr, at: Int32) throws -> Expr? {
        switch name {
        case "scheme", "path", "queryItems":
            return nil
        case "host":
            return resolvingAssignmentTarget ? nil : library(.urlComponentsHost, componentsArguments(base, at: at), .optional(.string), at: at)
        case "url":
            let text = library(.urlComponentsURL, componentsArguments(base, at: at), .optional(.string), at: at)
            return optionalURL(text, at: at)
        case "string":
            return library(.urlComponentsString, componentsArguments(base, at: at), .optional(.string), at: at)
        default:
            throw failure(.unsupportedMember, at: at, item: "URLComponents.\(name)", alternative: "use scheme, host, path, queryItems, url or string")
        }
    }

    private func optionalURL(_ text: Expr, at: Int32) -> Expr {
        let reader = Variable(name: "", isMutable: false, type: .optional(.string), owner: currentFunction)
        let unwrapped = Variable(name: "", isMutable: false, type: .string, owner: currentFunction)
        let urlType = TypeRef.structure(network.url)
        let result = Variable(name: "", isMutable: true, type: .optional(urlType), owner: currentFunction)
        let resultRead = Expr(.variable(result), type: result.type, position: at)
        let url = Expr(.structInit(network.url, [Expr(.variable(unwrapped), type: .string, position: at)]), type: urlType, position: at)
        return Expr(.viewStatements([
            .declare(reader, text),
            .assign(target: resultRead, value: Expr(.nilLiteral, type: result.type, position: at), position: at),
            .ifElse([.optionalBinding(unwrapped, Expr(.variable(reader), type: reader.type, position: at))], then: [
                .assign(target: resultRead, value: Expr(.optionalWrap(url), type: result.type, position: at), position: at),
            ], otherwise: []),
        ], result: result), type: result.type, position: at)
    }

    func checkComponentsSchemeWrite(_ place: Expr, operatorName: String, value: FoldedExpr, at: Int32) throws {
        guard let foundationNetwork, case .field(let base, 0) = place.kind, case .structure(let structure) = solver.shallow(base.type),
              structure === foundationNetwork.components else {
            return
        }
        guard operatorName == "=", case .leaf(let syntax) = value else {
            throw failure(.unsupportedMember, at: at, item: "URLComponents.scheme set from an expression", alternative: "set it to a string literal such as \"https\"")
        }
        if syntax.is(NilLiteralExprSyntax.self) { return }
        guard let literal = syntax.as(StringLiteralExprSyntax.self), literal.segments.allSatisfy({ $0.is(StringSegmentSyntax.self) }) else {
            throw failure(.unsupportedMember, at: at, item: "URLComponents.scheme set from an expression", alternative: "set it to a string literal such as \"https\"")
        }
        let scheme = literal.segments.compactMap { $0.as(StringSegmentSyntax.self)?.content.text }.joined()
        guard isValidScheme(scheme) else {
            throw failure(.unsupportedMember, at: at, item: "URLComponents.scheme \"\(scheme)\", which Foundation stops the program for", alternative: "use a scheme of letters, digits, +, - and ., starting with a letter, such as \"https\"")
        }
    }

    func rejectComponentsSchemeMutation(_ structure: StructDecl, field: Int, isPlainAssignment: Bool, at: Int32) throws {
        guard !isPlainAssignment, field == 0, let foundationNetwork, structure === foundationNetwork.components else { return }
        throw failure(.unsupportedMember, at: at, item: "URLComponents.scheme changed in place", alternative: "set it to a string literal such as \"https\"")
    }

    private func isValidScheme(_ scheme: String) -> Bool {
        guard let first = scheme.unicodeScalars.first, first.isASCII, CharacterSet.letters.contains(first) else { return false }
        return scheme.unicodeScalars.allSatisfy { $0.isASCII && (CharacterSet.alphanumerics.contains($0) || "+-.".unicodeScalars.contains($0)) }
    }
}
