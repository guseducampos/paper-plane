import EngineDiagnostics
import EngineIR
import SwiftParser
import SwiftSyntax

private let maximumExpressionDepth = 128

extension Resolver {
    func coerce(_ value: Expr, to expected: TypeRef, syntax: some SyntaxProtocol) throws -> Expr {
        try coerceResolved(value, to: expected, at: position(of: syntax))
    }

    private func reversedArray(_ value: Expr, to target: TypeRef) -> Expr? {
        guard case .builtin(.library(.arrayReversed), _) = value.kind, case .sequence(.reversed, let element) = solver.shallow(value.type),
              case .array(let wanted) = target, solver.unify(element, wanted) else { return nil }
        return asArray(value, element: element)
    }

    func coerceResolved(_ value: Expr, to expected: TypeRef, at position: Int32) throws -> Expr {
        let target = solver.shallow(expected)
        let actual = solver.shallow(value.type)
        if case .optional(let wrapped) = target {
            if case .optional = actual {
                if solver.unify(actual, target) { return value }
            } else if case .variable = actual, !solver.isLiteralVariable(actual) {
                if solver.unify(actual, target) { return value }
            }
            let inner = try coerceResolved(value, to: wrapped, at: position)
            solver.optionalPromotions += 1
            return Expr(.optionalWrap(inner), type: target, position: value.position)
        }
        if solver.unify(actual, target) { return value }
        if solver.isPoisoned(actual) || solver.isPoisoned(target) { throw ResolveAbort() }
        if let array = reversedArray(value, to: target) { return array }
        if case .stringLiteral(let text) = value.kind, actual == .string, let typed = try typedTextLiteral(text, as: target, at: value.position) {
            return typed
        }
        if isAnyError(target), let index = errorCaseIndex(of: actual) {
            return Expr(.enumCase(anyError, index, [value]), type: target, position: value.position)
        }
        if let program = programProtocol(of: target), programProtocol(of: actual) == nil, let wrapped = wrapInExistential(value, program) {
            return wrapped
        }
        throw failure(
            .typeMismatch,
            at: position,
            item: "cannot convert \(solver.describe(actual)) to \(solver.describe(target))"
        )
    }

    func expression(_ syntax: ExprSyntax, expected: TypeRef? = nil) throws -> Expr {
        expressionDepth += 1
        defer { expressionDepth -= 1 }
        guard expressionDepth <= maximumExpressionDepth else {
            throw failure(.unsupportedSyntax, at: position(of: syntax), item: "expression is nested too deeply")
        }
        let dispatched = try dispatchExpression(syntax, expected: expected)
        let value = syntax.is(FunctionCallExprSyntax.self) ? try checkedAsyncCall(dispatched) : dispatched
        guard let callee = throwingCallee(of: value) else { return value }
        return try checkedThrowingCall(value, callee: callee)
    }

    private func dispatchExpression(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr {
        if let substitute = computedBindingSubstitute(syntax) {
            return substitute
        }
        if let closure = try libraryMethodReference(syntax, expected: expected) {
            let outer = syntheticPosition
            syntheticPosition = position(of: syntax)
            defer { syntheticPosition = outer }
            return try dispatchExpression(closure, expected: expected)
        }
        if let context = chain, let root = context.root, !isOnSpine(syntax, of: root) {
            chain = nil
            defer { chain = context }
            return try dispatchExpression(syntax, expected: expected)
        }
        if chain == nil, spineHasOptionalChain(syntax) {
            return try withOptionalChain(syntax, expected: expected)
        }
        if let fixed = try fixedErasedValue(syntax, expected: expected) {
            return fixed
        }
        if let value = try firstClassValue(syntax, expected: expected) {
            return value
        }
        if let value = try localizedStringValue(syntax, expected: expected) {
            return value
        }
        if let value = try textValue(syntax) {
            return value
        }
        let at = position(of: syntax)
        switch syntax.as(ExprSyntaxEnum.self) {
        case .integerLiteralExpr(let node):
            return try integerLiteral(node, negated: false)
        case .floatLiteralExpr(let node):
            return try floatLiteral(node, negated: false)
        case .booleanLiteralExpr(let node):
            return Expr(.boolLiteral(node.literal.tokenKind == .keyword(.true)), type: .bool, position: at)
        case .stringLiteralExpr(let node):
            if node.openingPounds == nil, let value = node.representedLiteralValue, let typed = try typedTextLiteral(value, as: expected, at: at) {
                return typed
            }
            return try stringLiteral(node)
        case .nilLiteralExpr:
            return try nilLiteral(expected: expected, at: at)
        case .tupleExpr(let node):
            guard node.elements.count == 1, let element = node.elements.first, element.label == nil else {
                return try labeledTuple(node, expected: expected, at: at)
            }
            return try expression(element.expression, expected: expected)
        case .declReferenceExpr(let node):
            return try declarationReference(node)
        case .memberAccessExpr(let node):
            return try memberAccess(node, expected: expected)
        case .functionCallExpr(let node):
            return try call(node, expected: expected)
        case .subscriptCallExpr(let node):
            return try subscriptRead(node)
        case .sequenceExpr(let node):
            return try resolveFolded(try fold(node), expected: expected)
        case .prefixOperatorExpr(let node):
            return try prefixOperator(node, expected: expected)
        case .forceUnwrapExpr(let node):
            return try forceUnwrap(node)
        case .optionalChainingExpr(let node):
            return try optionalChainLink(node)
        case .arrayExpr(let node):
            return try arrayLiteral(node, expected: expected)
        case .closureExpr(let node):
            return try closure(node, expected: expected)
        case .dictionaryExpr(let node):
            return try dictionaryLiteral(node, expected: expected)
        case .ternaryExpr(let node):
            return try ternary(.leaf(node.condition), node.thenExpression, .leaf(node.elseExpression), expected: expected)
        case .ifExpr, .switchExpr:
            return try branchingValue(syntax, expected: expected)
        case .keyPathExpr(let node):
            if let expected, let function = try keyPathFunction(node, expected: expected) {
                return function
            }
            throw keyPathOutsideAFunction(node)
        case .tryExpr(let node):
            return try tryExpression(node, expected: expected)
        case .awaitExpr(let node):
            return try awaitExpression(node, expected: expected)
        case .asExpr(let node):
            throw failure(.unsupportedSyntax, at: position(of: node), item: "as cast")
        case .isExpr(let node):
            throw failure(.unsupportedSyntax, at: position(of: node), item: "is check")
        case .genericSpecializationExpr(let node):
            let name = text(of: node.expression)
            if let alternative = unsupportedTypeAlternative(name), knownUnsupportedTypes.contains(name) {
                throw failure(.unsupportedType, at: at, item: "type \(name)", alternative: alternative)
            }
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax))")
        default:
            throw failure(.unsupportedSyntax, at: at, item: "expression \(text(of: syntax))")
        }
    }

    func integerLiteralMagnitude(_ text: String) -> UInt? {
        let digits = String(text.filter { $0 != "_" })
        if digits.hasPrefix("0x") { return UInt(digits.dropFirst(2), radix: 16) }
        if digits.hasPrefix("0b") { return UInt(digits.dropFirst(2), radix: 2) }
        if digits.hasPrefix("0o") { return UInt(digits.dropFirst(2), radix: 8) }
        return UInt(digits)
    }

    private func integerLiteral(_ node: IntegerLiteralExprSyntax, negated: Bool) throws -> Expr {
        let at = position(of: node)
        let digits = String(node.literal.text.filter { $0 != "_" })
        let magnitude = integerLiteralMagnitude(node.literal.text)
        guard let unsignedValue = magnitude.map(Double.init) ?? Double(digits) else {
            throw failure(.unsupportedSyntax, at: at, item: "number \(digits) is too large", alternative: "write it in decimal or hexadecimal")
        }
        let doubleValue = unsignedValue * (negated ? -1 : 1)
        var intValue: Int?
        if let magnitude {
            intValue = negated
                ? Int(exactly: -Double(magnitude)) != nil && magnitude <= UInt(Int.max) + 1 ? Int(truncatingIfNeeded: 0 &- magnitude) : nil
                : Int(exactly: magnitude)
        }
        return Expr(.integerLiteral(intValue, doubleValue), type: solver.fresh(.integerLiteral), position: at)
    }

    private func floatLiteral(_ node: FloatLiteralExprSyntax, negated: Bool) throws -> Expr {
        let digits = String(node.literal.text.filter { $0 != "_" })
        guard let value = Double(digits) else {
            throw failure(.syntaxError, at: position(of: node), item: "invalid float literal \(digits)")
        }
        return Expr(.floatLiteral(negated ? -value : value), type: solver.fresh(.floatLiteral), position: position(of: node))
    }

    private func stringLiteral(_ node: StringLiteralExprSyntax) throws -> Expr {
        let at = position(of: node)
        if node.openingPounds != nil {
            throw failure(.unsupportedSyntax, at: at, item: "raw string literal")
        }
        if let value = node.representedLiteralValue {
            return Expr(.stringLiteral(value), type: .string, position: at)
        }
        var parts: [Expr] = []
        var pending = ""
        for segment in node.segments {
            switch segment {
            case .stringSegment(let text):
                pending += try unescape(text.content.text, at: position(of: text))
            case .expressionSegment(let interpolation):
                if !pending.isEmpty {
                    parts.append(Expr(.stringLiteral(pending), type: .string, position: at))
                    pending = ""
                }
                if node.id == formattedKeyLiteral, let formatted = try formattedPart(interpolation) {
                    parts.append(formatted)
                    continue
                }
                guard interpolation.expressions.count == 1, let element = interpolation.expressions.first, element.label == nil else {
                    throw interpolationArgumentsFailure(interpolation)
                }
                let value = try describedGeometry(try expression(element.expression))
                let isTextInKey = node.id == formattedKeyLiteral && solver.shallow(value.type) == .swiftUIValue(textValueType)
                if node.id == formattedKeyLiteral, !isTextInKey {
                    deferredChecks.append(.describableInText(value.type, position: position(of: element), value: value, owner: currentFunction))
                } else if !isTextInKey {
                    deferredChecks.append(.describable(value.type, position: position(of: element), value: value, owner: currentFunction))
                }
                parts.append(value)
            }
        }
        if !pending.isEmpty {
            parts.append(Expr(.stringLiteral(pending), type: .string, position: at))
        }
        return Expr(.interpolation(parts), type: .string, position: at)
    }

    private func unescape(_ raw: String, at position: Int32) throws -> String {
        guard raw.contains("\\") else { return raw }
        var result = ""
        var iterator = raw.makeIterator()
        while let character = iterator.next() {
            guard character == "\\" else {
                result.append(character)
                continue
            }
            switch iterator.next() {
            case "n": result.append("\n")
            case "t": result.append("\t")
            case "r": result.append("\r")
            case "0": result.append("\0")
            case "\\": result.append("\\")
            case "\"": result.append("\"")
            case "'": result.append("'")
            case "u":
                _ = iterator.next()
                var digits = ""
                while let digit = iterator.next(), digit != "}" {
                    digits.append(digit)
                }
                guard let scalarValue = UInt32(digits, radix: 16), let scalar = Unicode.Scalar(scalarValue) else {
                    throw failure(.syntaxError, at: position, item: "invalid unicode escape")
                }
                result.unicodeScalars.append(scalar)
            case nil:
                break
            default:
                throw failure(.syntaxError, at: position, item: "invalid escape sequence")
            }
        }
        return result
    }

    private func nilLiteral(expected: TypeRef?, at: Int32) throws -> Expr {
        if let expected, case .optional = solver.shallow(expected) {
            return Expr(.nilLiteral, type: expected, position: at)
        }
        if let expected, solver.isUnresolved(expected) {
            let wrapped = solver.fresh()
            if solver.unify(expected, .optional(wrapped)) {
                return Expr(.nilLiteral, type: expected, position: at)
            }
        }
        if expected != nil {
            throw failure(.typeMismatch, at: at, item: "nil requires an optional type")
        }
        let type: TypeRef = .optional(solver.fresh())
        deferredChecks.append(.inferred(type, item: "nil", position: at))
        return Expr(.nilLiteral, type: type, position: at)
    }

    private func declarationReference(_ node: DeclReferenceExprSyntax) throws -> Expr {
        let name = node.baseName.text
        let at = position(of: node)
        if node.argumentNames != nil {
            throw failure(.unsupportedSyntax, at: at, item: "compound name \(text(of: node))")
        }
        if name.hasPrefix("$"), name.dropFirst().first?.isNumber == false {
            if case .valueAlias(let make)? = lookup(name) {
                return try make()
            }
            return try projectedState(String(name.dropFirst()), at: at)
        }
        if name.hasPrefix("$") {
            try requireOwnShorthand(node, at: at)
        }
        return try reference(to: name, at: at)
    }

    private func requireOwnShorthand(_ node: DeclReferenceExprSyntax, at: Int32) throws {
        guard let closure = innermostClosure(of: Syntax(node)) else { return }
        if closure.signature != nil {
            throw failure(
                .typeMismatch,
                at: at,
                item: "\(node.baseName.text) inside a closure that has explicit parameters",
                alternative: "name the outer closure's parameter, as in { item in ... }, and use that name"
            )
        }
        guard scopeDeclaring(node.baseName.text)?.shorthandClosure == closure.id else {
            throw failure(
                .typeMismatch,
                at: at,
                item: "\(node.baseName.text) inside a closure that takes no parameters",
                alternative: "name the outer closure's parameter, as in { item in ... }, and use that name"
            )
        }
    }

    private func innermostClosure(of node: Syntax) -> ClosureExprSyntax? {
        var current = node.parent
        while let candidate = current {
            if let closure = candidate.as(ClosureExprSyntax.self) { return closure }
            current = candidate.parent
        }
        return nil
    }

    func reference(to name: String, at: Int32) throws -> Expr {
        let found = lookup(name)
        if let base = try libraryExtensionFileScopeBase(name, found: found, at: at) {
            return try valueMember(name, base: base, at: at)
        }
        if isFileScopeOrMissing(found) {
            try rejectGlobalShadowedByViewMember(name, at: at)
        }
        switch found {
        case .variable(let variable):
            recordUse(of: variable)
            if isReceivedView(variable) {
                return readReceivedView(variable, at: at)
            }
            return Expr(.variable(variable), type: variable.type, position: at)
        case .selfMember(let selfVariable, let type):
            recordUse(of: selfVariable)
            let base = Expr(.variable(selfVariable), type: type, position: at)
            return try valueMember(name, base: base, at: at)
        case .alias(let pair, let field):
            return pairField(pair, field, at: at)
        case .valueAlias(let make):
            return try make()
        case .misplacedMember(let owner, let isStatic):
            throw misplacedMember(name, owner: owner, isStatic: isStatic, at: at)
        case .staticMember(let owner):
            if let read = try staticPropertyRead(name, of: owner, at: at) { return read }
            if case .enumeration(let enumeration) = owner, isEnumCase(name, of: owner) {
                return try enumConstruction(enumeration, name, arguments: nil, at: at)
            }
            throw failure(.unsupportedSyntax, at: at, item: "static method \(name) used as a value")
        case nil:
            break
        }
        if let overloads = visibleGlobalFunctions(name) {
            guard overloads.count == 1 else {
                throw failure(.ambiguous, at: at, item: "ambiguous use of \(name)")
            }
            if overloads[0].isThrowing {
                throw failure(.unsupportedSyntax, at: at, item: "throwing function \(name) used as a value", alternative: "call it inside a closure, as in { try? \(name)() }")
            }
            if overloads[0].isAsync {
                throw failure(.asyncContext, at: at, item: "async function \(name) used as a value", alternative: "start it in a task, as in { Task { await \(name)() } }")
            }
            try rejectInoutFunctionValue(overloads[0], at: at)
            return Expr(.functionReference(overloads[0]), type: overloads[0].functionType, position: at)
        }
        if name.hasPrefix("$") {
            throw failure(.unknownName, at: at, item: name)
        }
        if structNamed(name) != nil || enumNamed(name) != nil {
            throw failure(.unsupportedSyntax, at: at, item: "type name \(name) used as a value")
        }
        if visibleGenericDeclaration(name) != nil {
            throw missingTypeArguments(name, at: at)
        }
        try requireVisibleTopLevelName(name, at: at)
        throw failure(.unknownName, at: at, item: name, alternative: unknownNameAlternative(name))
    }

    private func memberAccess(_ node: MemberAccessExprSyntax, expected: TypeRef?) throws -> Expr {
        let name = node.declName.baseName.text
        let at = position(of: node.declName)
        if node.declName.argumentNames != nil {
            throw failure(.unsupportedSyntax, at: at, item: "compound name \(text(of: node.declName))", alternative: "write \(name)(...)")
        }
        guard let baseSyntax = node.base else {
            return try implicitMember(name, arguments: nil, expected: expected, at: at)
        }
        if let namespace = try capabilityNamespace(baseSyntax) {
            return try capabilityStaticMember(namespace, name, at: at)
        }
        if let owner = libraryExtensionStaticOwner(baseSyntax), let read = try staticPropertyRead(name, of: owner, at: at) {
            return read
        }
        if let typeName = baseSyntax.as(DeclReferenceExprSyntax.self)?.baseName.text, let value = try foundationStaticMember(typeName, name, at: at) {
            return value
        }
        if let typeName = baseSyntax.as(DeclReferenceExprSyntax.self)?.baseName.text, let value = try networkStaticMember(typeName, name, at: at) {
            return value
        }
        if let value = try taskStaticMember(node, at: at) {
            return value
        }
        if let owner = try typeReference(baseSyntax) {
            if let read = try staticPropertyRead(name, of: owner, at: at) {
                return read
            }
            if nestedType(name, in: owner) != nil {
                throw failure(.unsupportedSyntax, at: at, item: "type name \(typeName(of: owner)).\(name) used as a value")
            }
            if case .enumeration(let enumeration) = solver.shallow(owner) {
                if name == "allCases", let cases = try allCases(of: enumeration, at: at) {
                    return cases
                }
                return try enumConstruction(enumeration, name, arguments: nil, at: at)
            }
            throw failure(.unsupportedMember, at: at, item: "static member \(typeName(of: owner)).\(name)")
        }
        if let typeName = baseSyntax.as(DeclReferenceExprSyntax.self)?.baseName.text, lookup(typeName) == nil {
            if let value = numberTypeStaticProperty(typeName, name, at: at) {
                return value
            }
            if typeName == "String", name == "init" {
                return try stringInitializerReference(expected: expected, at: at)
            }
            if ["Int", "Double", "String", "Bool", uuidTypeName].contains(typeName) {
                throw failure(.unsupportedMember, at: at, item: "\(typeName).\(name)")
            }
            if importsSwiftUI, typeName == "Binding" {
                throw unsupportedBindingConstruction(name, at: at)
            }
        }
        let permitsAsciiValue = consumePermittedAsciiValue(node)
        let base = try expression(baseSyntax)
        settleLiteralBase(base)
        if permitsAsciiValue, solver.shallow(base.type) == .character {
            return asciiValue(of: base, at: at)
        }
        return try valueMember(name, base: base, at: at)
    }

    func settleLiteralBase(_ base: Expr) {
        guard solver.isLiteralVariable(base.type) else { return }
        _ = solver.unify(base.type, solver.isIntegerLiteralVariable(base.type) ? .int : .double)
    }

    func isInsideType(_ owner: TypeRef, declaredIn file: Int? = nil) -> Bool {
        if files.count > 1, let file, file != currentFileIndex {
            return false
        }
        let resolvedOwner = solver.shallow(owner)
        func encloses(_ type: TypeRef) -> Bool {
            outerTypeChain(from: solver.shallow(type)).contains(resolvedOwner)
        }
        if let fieldDefaultOwner, encloses(.structure(fieldDefaultOwner)) { return true }
        if let declarationContext, encloses(declarationContext) { return true }
        var function: FunctionDecl? = currentFunction
        while let current = function {
            if let selfVariable = current.selfVariable, encloses(classOwner(of: selfVariable.type).map { .structure($0) } ?? selfVariable.type) { return true }
            if let owner = staticFunctionOwners[ObjectIdentifier(current)], encloses(owner) { return true }
            function = current.parent
        }
        return false
    }

    func requireAccess(isPrivate: Bool, isFileprivate: Bool = false, isPublic: Bool = false, declaredIn file: Int? = nil, in owner: TypeRef, _ name: String, at: Int32) throws {
        try requireModuleAccess(declaredIn: file, isPublic: isPublic, name, at: at)
        if isPrivate, !isInsideType(owner, declaredIn: file) {
            throw failure(.unsupportedMember, at: at, item: "private member \(name)")
        }
        if isFileprivate, files.count > 1, let file, file != currentFileIndex {
            throw failure(.unsupportedMember, at: at, item: "fileprivate member \(name)")
        }
    }

    func requireFieldAccess(_ field: StructField, in owner: TypeRef, at: Int32) throws {
        try requireAccess(
            isPrivate: field.isPrivate,
            isFileprivate: field.accessRank == .fileprivate,
            isPublic: field.accessRank == .public,
            declaredIn: fieldFile[ObjectIdentifier(field)],
            in: owner,
            field.name,
            at: at
        )
    }

    func requireFunctionAccess(_ function: FunctionDecl, in owner: TypeRef, _ name: String, at: Int32) throws {
        try requireAccess(
            isPrivate: function.isPrivate,
            isFileprivate: function.isBelowInternalAccess && !function.isPrivate,
            isPublic: function.isPublic,
            declaredIn: functionFile[ObjectIdentifier(function)],
            in: owner,
            name,
            at: at
        )
    }

    func visibleOverloads(_ overloads: [FunctionDecl], in owner: TypeRef) -> [FunctionDecl] {
        let visible = overloads.filter { function in
            let file = functionFile[ObjectIdentifier(function)]
            if !isVisibleAcrossModules(declaredIn: file, isPublic: function.isPublic) {
                return false
            }
            if function.isPrivate {
                return isInsideType(owner, declaredIn: file)
            }
            if function.isBelowInternalAccess, files.count > 1, let file, file != currentFileIndex {
                return false
            }
            return true
        }
        return visible.isEmpty ? overloads : visible
    }

    func valueMember(_ name: String, base: Expr, at: Int32) throws -> Expr {
        if isTimerPublisher(base.type) {
            throw timerMemberFailure(name, at: at)
        }
        if let member = try errorMember(name, base: base, at: at) {
            return member
        }
        if case .structure(let structure) = solver.shallow(base.type), structure === taskHandleDeclaration {
            throw failure(.unsupportedMember, at: at, item: "Task.\(name)", alternative: "keep the task's result in @State, and call cancel() to stop it")
        }
        if isErasedView(base.type) {
            throw failure(.unsupportedMember, at: at, item: "\(name) of generic view content", alternative: "use the content only as a view in body, as in content() or content.padding()")
        }
        if isScrollProxy(base.type) {
            throw failure(.unsupportedMember, at: at, item: "ScrollViewProxy.\(name)", alternative: scrollToAlternative)
        }
        if isTimeZone(base.type) {
            return try timeZoneMember(name, base: base, at: at)
        }
        if isCalendar(base.type), name != "timeZone" {
            throw failure(.unsupportedMember, at: at, item: "Calendar.\(name)", alternative: calendarAlternative)
        }
        if isData(base.type) {
            return try dataMember(name, base: base, at: at)
        }
        if let member = try networkMember(name, base: base, at: at) {
            return member
        }
        if isJSONDecoder(base.type) {
            return try decoderMember(name, base: base, at: at)
        }
        if isJSONEncoder(base.type) {
            return try encoderMember(name, base: base, at: at)
        }
        if let member = try geometryMember(name, base: base, at: at) {
            return member
        }
        if let member = try pathMember(name, base: base, at: at) {
            return member
        }
        if let member = try libraryExtensionValueMember(name, base: base, at: at) {
            return member
        }
        switch solver.shallow(base.type) {
        case .structure(let structure):
            if structure.isClass {
                requireMainActorClassAccess(structure, name, at: at)
            }
            if let index = structure.fields.firstIndex(where: { $0.name == name }) {
                let field = structure.fields[index]
                try requireFieldAccess(field, in: .structure(classOwners[ObjectIdentifier(structure)] ?? structure), at: at)
                try rejectStateAccessInInitializer(field, of: base, at: at)
                let read = Expr(.field(objectContents(base), index), type: field.type, position: at)
                if case .stateBox(let value) = field.type, field.isStateBox {
                    return Expr(field.isBinding ? .bindingValue(read) : .stateValue(read), type: value, position: at)
                }
                return read
            }
            if let getter = members[ObjectIdentifier(structure)]?.computed[name] {
                try requireFunctionAccess(getter, in: .structure(structure), name, at: at)
                if getter.result == .view, !isReadingViewHelper || name == "body" {
                    throw failure(.unsupportedMember, at: at, item: "reading \(name) as a value", alternative: "use the view directly in a view builder")
                }
                return Expr(.call(getter, [base]), type: getter.result, position: at)
            }
            if let methods = members[ObjectIdentifier(structure)]?.methods[name] {
                if let value = try methodValue(methods, base: base, name: name, at: at) { return value }
                throw failure(.unsupportedSyntax, at: at, item: "method \(name) used as a value")
            }
            if let provided = try protocolMemberBase(name, of: base, at: at) {
                return try valueMember(name, base: provided.base, at: at)
            }
            if hasStaticMember(name, on: base.type) {
                throw failure(.unknownName, at: at, item: "static member '\(name)' used on an instance", alternative: "write \(structure.name).\(name)")
            }
            if let failure = selfMemberInClassInitializer(name, of: structure, at: at) {
                throw failure
            }
            if let storage = try stateStorageInInitializer(name, of: structure, base: base, at: at) {
                return storage
            }
            throw failure(.unknownName, at: at, item: "\(structure.name).\(name)")
        case .enumeration(let enumeration):
            if let getter = members[ObjectIdentifier(enumeration)]?.computed[name] {
                try requireFunctionAccess(getter, in: .enumeration(enumeration), name, at: at)
                return Expr(.call(getter, [base]), type: getter.result, position: at)
            }
            if members[ObjectIdentifier(enumeration)]?.methods[name] != nil {
                throw failure(.unsupportedSyntax, at: at, item: "method \(name) used as a value")
            }
            if let provided = try protocolMemberBase(name, of: base, at: at) {
                return try valueMember(name, base: provided.base, at: at)
            }
            if hasStaticMember(name, on: base.type) {
                throw failure(.unknownName, at: at, item: "static member '\(name)' used on an instance", alternative: "write \(enumeration.name).\(name)")
            }
            throw failure(.unknownName, at: at, item: "\(enumeration.name).\(name)")
        case .array(let element):
            switch name {
            case "count": return Expr(.builtin(.arrayCount, [base]), type: .int, position: at)
            case "isEmpty": return Expr(.builtin(.arrayIsEmpty, [base]), type: .bool, position: at)
            case "first": return Expr(.builtin(.arrayFirst, [base]), type: .optional(element), position: at)
            case "last": return Expr(.builtin(.arrayLast, [base]), type: .optional(element), position: at)
            case "indices":
                let zero = Expr(.integerLiteral(0, 0), type: .int, position: at)
                return library(.makeRange, [zero, Expr(.builtin(.arrayCount, [base]), type: .int, position: at)], .range(closed: false), at: at)
            default: throw failure(.unsupportedMember, at: at, item: "Array.\(name)")
            }
        case .string, .substring, .character:
            return try textMember(name, base: base, at: at)
        case .int, .double:
            return try numberMember(name, base: base, at: at)
        case .sequence(let kind, let element):
            return try sequenceMember(name, kind: kind, base: base, element: element, at: at)
        case .date:
            return try dateMember(name, base: base, at: at)
        case .range(let closed):
            return try rangeMember(name, closed: closed, base: base, at: at)
        case .uuid:
            guard name == "uuidString" else {
                throw failure(.unsupportedMember, at: at, item: "UUID.\(name)", alternative: "read uuidString")
            }
            return Expr(.builtin(.uuidString, [base]), type: .string, position: at)
        case .stateBox:
            return try bindingMember(name, base: base, at: at)
        case .variable where solver.isPoisoned(base.type):
            throw ResolveAbort()
        case .variable:
            throw failure(.ambiguous, at: at, item: "cannot infer the type of the base of .\(name)")
        case .optional:
            throw failure(.typeMismatch, at: at, item: "optional value must be unwrapped to access \(name)")
        default:
            throw failure(.unsupportedMember, at: at, item: "\(solver.describe(base.type)).\(name)")
        }
    }

    func implicitMember(_ name: String, arguments: CallArguments?, expected: TypeRef?, at: Int32) throws -> Expr {
        guard let expected else {
            throw failure(.ambiguous, at: at, item: "implicit member .\(name) needs a contextual type")
        }
        var type = solver.shallow(expected)
        if case .optional(let wrapped) = type, let optionalMember = try optionalImplicitMember(name, arguments, expected: expected, wrapped: wrapped, at: at) {
            return optionalMember
        }
        while case .optional(let wrapped) = type {
            type = solver.shallow(wrapped)
        }
        if case .stateBox(let wrapped) = type, name == "constant" {
            return try constantBinding(arguments, wrapped: wrapped, at: at)
        }
        if arguments == nil, let value = try foundationImplicitMember(name, type: type, at: at) {
            return value
        }
        if let value = try staticImplicitMember(name, arguments: arguments, type: type, at: at) {
            return value
        }
        guard case .enumeration(let enumeration) = type else {
            if solver.isPoisoned(type) { throw ResolveAbort() }
            if solver.isUnresolved(type) {
                throw failure(.ambiguous, at: at, item: "implicit member .\(name) needs a contextual type")
            }
            throw failure(.unknownName, at: at, item: ".\(name) on \(solver.describe(type))")
        }
        return try enumConstruction(enumeration, name, arguments: arguments, at: at)
    }

    private func optionalImplicitMember(_ name: String, _ arguments: CallArguments?, expected: TypeRef, wrapped: TypeRef, at: Int32) throws -> Expr? {
        if name == "none", arguments == nil {
            return Expr(.nilLiteral, type: expected, position: at)
        }
        guard name == "some", let arguments, arguments.items.count == 1, let argument = arguments.items.first, argument.label == nil else {
            return nil
        }
        let value = try coerce(try expression(argument.value, expected: wrapped), to: wrapped, syntax: argument.value)
        return Expr(.optionalWrap(value), type: expected, position: at)
    }

    func enumConstruction(_ enumeration: EnumDecl, _ name: String, arguments: CallArguments?, at: Int32) throws -> Expr {
        guard let enumCase = enumeration.cases.first(where: { $0.name == name }) else {
            throw failure(.unknownName, at: at, item: "\(enumeration.name).\(name)")
        }
        let type = TypeRef.enumeration(enumeration)
        guard let arguments else {
            guard enumCase.payload.isEmpty else {
                throw failure(.unsupportedSyntax, at: at, item: "enum case \(name) used as a function")
            }
            return Expr(.enumCase(enumeration, enumCase.index, []), type: type, position: at)
        }
        guard arguments.items.count == enumCase.payload.count else {
            throw failure(.wrongArguments, at: at, item: "\(enumeration.name).\(name) takes \(enumCase.payload.count) arguments")
        }
        var values: [Expr] = []
        for (argument, field) in zip(arguments.items, enumCase.payload) {
            guard argument.label == field.label else {
                throw failure(.wrongArguments, at: argument.position, item: "wrong label for \(enumeration.name).\(name)")
            }
            values.append(try coerce(try expression(argument.value, expected: field.type), to: field.type, syntax: argument.value))
        }
        return Expr(.enumCase(enumeration, enumCase.index, values), type: type, position: at)
    }

    private func subscriptRead(_ node: SubscriptCallExprSyntax) throws -> Expr {
        let at = position(of: node)
        let base = try expression(node.calledExpression)
        if case .stateBox = solver.shallow(base.type), node.arguments.count == 1, let argument = node.arguments.first {
            return try bindingElement(base, argument, at: at)
        }
        if dictionaryParts(base.type) != nil {
            return try dictionarySubscript(node, base: base, at: at)
        }
        guard case .array(let element) = solver.shallow(base.type) else {
            if solver.isPoisoned(base.type) { throw ResolveAbort() }
            if [.string, .substring].contains(solver.shallow(base.type)) {
                throw failure(.unsupportedMember, at: at, item: "subscript on \(solver.describe(base.type)), which takes a String.Index", alternative: stringIndexAlternative)
            }
            if case .sequence = solver.shallow(base.type) {
                throw failure(.unsupportedMember, at: at, item: "subscript on \(solver.describe(base.type))", alternative: "wrap it in Array(...) first, because a slice keeps its base's indexes")
            }
            throw failure(.unsupportedMember, at: at, item: "subscript on \(solver.describe(base.type))")
        }
        guard node.arguments.count == 1, let argument = node.arguments.first, argument.label == nil else {
            throw failure(.unsupportedMember, at: at, item: "subscript arguments \(text(of: node.arguments))")
        }
        let index = try coerce(try expression(argument.expression, expected: .int), to: .int, syntax: argument.expression)
        return Expr(.subscriptGet(base, index), type: element, position: at)
    }

    func resolveFolded(_ folded: FoldedExpr, expected: TypeRef?) throws -> Expr {
        switch folded {
        case .leaf(let syntax):
            return try expression(syntax, expected: expected)
        case .binary(let name, let left, let right, let at):
            return try binary(name, left, right, expected: expected, at: at)
        case .ternary(let condition, let then, let otherwise):
            return try ternary(condition, then, otherwise, expected: expected)
        case .assignment(_, let target, _, let at):
            throw failure(.unsupportedSyntax, at: at, item: "assignment used as a value: \(text(of: target))")
        }
    }

    private func binary(_ name: String, _ left: FoldedExpr, _ right: FoldedExpr, expected: TypeRef?, at: Int32) throws -> Expr {
        switch name {
        case "+", "-", "*", "/", "%":
            return try arithmetic(name, left, right, expected: expected, at: at)
        case "==", "!=", "<", "<=", ">", ">=":
            return try comparison(name, left, right, at: at)
        case "===", "!==":
            return try identityComparison(negated: name == "!==", left, right, at: at)
        case "&&":
            let lhs = try coerceResolved(try resolveFolded(left, expected: .bool), to: .bool, at: left.position(using: self))
            let rhs = try coerceResolved(try resolveFolded(right, expected: .bool), to: .bool, at: right.position(using: self))
            return Expr(.logicalAnd(lhs, rhs), type: .bool, position: at)
        case "||":
            let lhs = try coerceResolved(try resolveFolded(left, expected: .bool), to: .bool, at: left.position(using: self))
            let rhs = try coerceResolved(try resolveFolded(right, expected: .bool), to: .bool, at: right.position(using: self))
            return Expr(.logicalOr(lhs, rhs), type: .bool, position: at)
        case "??":
            return try nilCoalescing(left, right, expected: expected, at: at)
        case "..<", "...":
            return try rangeValue(left, right, closed: name == "...", at: at)
        case "as", "as?", "as!", "is":
            return try castExpression(name, left, right, at: at)
        default:
            throw failure(.unsupportedSyntax, at: at, item: "operator \(name)")
        }
    }

    private func arithmetic(_ name: String, _ left: FoldedExpr, _ right: FoldedExpr, expected: TypeRef?, at: Int32) throws -> Expr {
        let operators: [String: ArithmeticOperator] = ["+": .add, "-": .subtract, "*": .multiply, "/": .divide, "%": .remainder]
        let hint = expected.flatMap { solver.isUnresolved($0) ? nil : $0 }
        let lhs = try resolveFolded(left, expected: hint)
        if solver.shallow(lhs.type) == .date {
            return try dateArithmetic(name, left: lhs, right: try resolveFolded(right, expected: .double), at: at)
        }
        let rhs = try resolveFolded(right, expected: lhs.type)
        if name == "+", let joined = mixedTextConcatenation(lhs, rhs, at: at) {
            return joined
        }
        if !solver.unify(lhs.type, rhs.type) {
            if solver.isPoisoned(lhs.type) || solver.isPoisoned(rhs.type) { throw ResolveAbort() }
            throw failure(
                .typeMismatch,
                at: at,
                item: "'\(name)' cannot be applied to \(solver.describe(lhs.type)) and \(solver.describe(rhs.type))"
            )
        }
        if name == "%", !solver.unify(lhs.type, .int) {
            throw failure(.typeMismatch, at: at, item: "'%' requires Int")
        }
        deferredChecks.append(.arithmetic(lhs.type, operatorName: name, position: at))
        let arithmeticOperator = operators[name] ?? .add
        deferredChecks.append(.constantArithmetic(arithmeticOperator, lhs, rhs, position: at))
        return Expr(.arithmetic(arithmeticOperator, lhs, rhs), type: lhs.type, position: at)
    }

    private func mixedTextConcatenation(_ lhs: Expr, _ rhs: Expr, at: Int32) -> Expr? {
        let left = solver.shallow(lhs.type)
        let right = solver.shallow(rhs.type)
        let isMixed = (left == .string && right == .substring) || (left == .substring && right == .string) || (left == .substring && right == .substring)
        guard isMixed else { return nil }
        return Expr(.interpolation([lhs, rhs]), type: left, position: at)
    }

    private func comparison(_ name: String, _ left: FoldedExpr, _ right: FoldedExpr, at: Int32) throws -> Expr {
        let operators: [String: ComparisonOperator] = [
            "==": .equal, "!=": .notEqual, "<": .less, "<=": .lessOrEqual, ">": .greater, ">=": .greaterOrEqual,
        ]
        if name == "==" || name == "!=" {
            if case .leaf(let syntax) = right, syntax.is(NilLiteralExprSyntax.self) {
                return try nilComparison(left, negated: name == "!=", at: at)
            }
            if case .leaf(let syntax) = left, syntax.is(NilLiteralExprSyntax.self) {
                return try nilComparison(right, negated: name == "!=", at: at)
            }
        }
        var lhs: Expr
        var rhs: Expr
        if case .leaf = left, let literalSide = try textualLiteralComparison(left, right) {
            (lhs, rhs) = literalSide
        } else {
            lhs = try resolveFolded(left, expected: nil)
            rhs = try textualLiteral(right, matching: lhs.type) ?? resolveFolded(right, expected: lhs.type)
        }
        if isOptional(lhs.type) || isOptional(rhs.type) {
            guard name == "==" || name == "!=" else {
                throw failure(.typeMismatch, at: at, item: "'\(name)' cannot be applied to optional values")
            }
            let optionalType = isOptional(lhs.type) ? lhs.type : rhs.type
            lhs = try coerceResolved(lhs, to: optionalType, at: at)
            rhs = try coerceResolved(rhs, to: optionalType, at: at)
            let comparison = Expr(.comparison(operators[name] ?? .equal, lhs, rhs), type: .bool, position: at)
            deferredChecks.append(.equality(comparison, operatorName: name, position: at))
            return comparison
        }
        if !solver.unify(lhs.type, rhs.type) {
            if solver.isPoisoned(lhs.type) || solver.isPoisoned(rhs.type) { throw ResolveAbort() }
            throw failure(
                .typeMismatch,
                at: at,
                item: "'\(name)' cannot compare \(solver.describe(lhs.type)) and \(solver.describe(rhs.type))"
            )
        }
        lhs.type = rhs.type
        rhs.type = lhs.type
        let comparison = Expr(.comparison(operators[name] ?? .equal, lhs, rhs), type: .bool, position: at)
        if name == "==" || name == "!=" {
            deferredChecks.append(.equality(comparison, operatorName: name, position: at))
        } else {
            deferredChecks.append(.comparable(lhs.type, operatorName: name, position: at))
        }
        return comparison
    }

    private func textualLiteralComparison(_ left: FoldedExpr, _ right: FoldedExpr) throws -> (Expr, Expr)? {
        guard case .leaf(let syntax) = left, syntax.is(StringLiteralExprSyntax.self) else { return nil }
        let rhs = try resolveFolded(right, expected: nil)
        guard let lhs = try textualLiteral(left, matching: rhs.type) else {
            let literal = try resolveFolded(left, expected: rhs.type)
            return (literal, rhs)
        }
        return (lhs, rhs)
    }

    private func isOptional(_ type: TypeRef) -> Bool {
        if case .optional = solver.shallow(type) { return true }
        return false
    }

    private func nilComparison(_ operand: FoldedExpr, negated: Bool, at: Int32) throws -> Expr {
        let member: MemberAccessExprSyntax? = if case .leaf(let syntax) = operand { asciiValueMember(in: syntax) } else { nil }
        let value = try withPermittedAsciiValue(member) { try resolveFolded(operand, expected: nil) }
        guard isOptional(value.type) else {
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.unsupportedSyntax, at: at, item: "comparing a non-optional value with nil")
        }
        return Expr(.isNil(value, negated: negated), type: .bool, position: at)
    }

    private func nilCoalescing(_ left: FoldedExpr, _ right: FoldedExpr, expected: TypeRef?, at: Int32) throws -> Expr {
        let lhs = try resolveFolded(left, expected: expected.map { isOptional($0) ? $0 : .optional($0) })
        guard case .optional(let wrapped) = solver.shallow(lhs.type) else {
            if solver.isPoisoned(lhs.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: at, item: "left side of ?? must be optional, got \(solver.describe(lhs.type))")
        }
        var rightIsNil = false
        if case .leaf(let syntax) = right, syntax.is(NilLiteralExprSyntax.self) {
            rightIsNil = true
        }
        let rhs = try resolveFolded(right, expected: rightIsNil && !isOptional(wrapped) ? lhs.type : wrapped)
        if isOptional(rhs.type), !isOptional(wrapped) {
            let value = try coerceResolved(rhs, to: lhs.type, at: right.position(using: self))
            return Expr(.optionalFallback(lhs, value), type: lhs.type, position: at)
        }
        let value = try coerceResolved(rhs, to: wrapped, at: right.position(using: self))
        return Expr(.nilCoalesce(lhs, value), type: wrapped, position: at)
    }

    private func ternary(_ condition: FoldedExpr, _ then: ExprSyntax, _ otherwise: FoldedExpr, expected: TypeRef?) throws -> Expr {
        let test = try coerceResolved(try resolveFolded(condition, expected: .bool), to: .bool, at: condition.position(using: self))
        if expected == nil, isImplicitMemberChain(then), case .leaf(let other) = otherwise, !isImplicitMemberChain(other) {
            let second = try expression(other)
            return try ternary(test: test, then, .leaf(other), resolvedOtherwise: second)
        }
        let first = try expression(then, expected: expected)
        let second = try resolveFolded(otherwise, expected: expected ?? first.type)
        let at = position(of: then)
        if let expected {
            let left = try coerceResolved(first, to: expected, at: at)
            let right = try coerceResolved(second, to: expected, at: otherwise.position(using: self))
            return Expr(.ternary(test, left, right), type: expected, position: at)
        }
        if !isOptional(first.type), isOptional(second.type) {
            let left = try coerceResolved(first, to: second.type, at: at)
            return Expr(.ternary(test, left, second), type: second.type, position: at)
        }
        let right = try coerceResolved(second, to: first.type, at: otherwise.position(using: self))
        return Expr(.ternary(test, first, right), type: first.type, position: at)
    }

    private func ternary(test: Expr, _ then: ExprSyntax, _ otherwise: FoldedExpr, resolvedOtherwise second: Expr) throws -> Expr {
        let first = try expression(then, expected: second.type)
        let left = try coerceResolved(first, to: second.type, at: position(of: then))
        return Expr(.ternary(test, left, second), type: second.type, position: position(of: then))
    }

    private func isImplicitMemberChain(_ syntax: ExprSyntax) -> Bool {
        var current = syntax
        while true {
            if let call = current.as(FunctionCallExprSyntax.self) {
                current = call.calledExpression
            } else if let member = current.as(MemberAccessExprSyntax.self) {
                guard let base = member.base else { return true }
                current = base
            } else {
                return false
            }
        }
    }

    private func prefixOperator(_ node: PrefixOperatorExprSyntax, expected: TypeRef?) throws -> Expr {
        let at = position(of: node)
        switch node.operator.text {
        case "-":
            if let literal = node.expression.as(IntegerLiteralExprSyntax.self) {
                return try integerLiteral(literal, negated: true)
            }
            if let literal = node.expression.as(FloatLiteralExprSyntax.self) {
                return try floatLiteral(literal, negated: true)
            }
            let value = try expression(node.expression, expected: expected)
            deferredChecks.append(.numericArgument(value.type, item: "unary minus", position: at))
            return Expr(.negate(value), type: value.type, position: at)
        case "!":
            let value = try coerce(try expression(node.expression, expected: .bool), to: .bool, syntax: node.expression)
            return Expr(.logicalNot(value), type: .bool, position: at)
        case "+":
            let value = try expression(node.expression, expected: expected)
            deferredChecks.append(.numericArgument(value.type, item: "unary plus", position: at))
            return value
        default:
            throw failure(.unsupportedSyntax, at: at, item: "prefix operator \(node.operator.text)")
        }
    }

    private func forceUnwrap(_ node: ForceUnwrapExprSyntax) throws -> Expr {
        let at = position(of: node)
        let value = try expression(node.expression)
        if let rejection = bindingOptionalAccess(value, at: at) { throw rejection }
        guard case .optional(let wrapped) = solver.shallow(value.type) else {
            if solver.isPoisoned(value.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: at, item: "cannot force unwrap \(solver.describe(value.type))")
        }
        return Expr(.forceUnwrap(value), type: wrapped, position: at)
    }

    func spineChild(of node: ExprSyntax) -> ExprSyntax? {
        switch node.as(ExprSyntaxEnum.self) {
        case .optionalChainingExpr(let link):
            return link.expression
        case .memberAccessExpr(let member):
            return member.base
        case .functionCallExpr(let call):
            return call.calledExpression
        case .subscriptCallExpr(let subscriptCall):
            return subscriptCall.calledExpression
        case .forceUnwrapExpr(let unwrap):
            return unwrap.expression
        default:
            return nil
        }
    }

    private func spineHasOptionalChain(_ syntax: ExprSyntax) -> Bool {
        var current: ExprSyntax? = syntax
        var remaining = maximumExpressionDepth
        while let node = current, remaining > 0 {
            remaining -= 1
            if node.is(OptionalChainingExprSyntax.self) { return true }
            current = spineChild(of: node)
        }
        return false
    }

    private func isOnSpine(_ syntax: ExprSyntax, of root: ExprSyntax) -> Bool {
        var current = syntax
        var remaining = maximumExpressionDepth
        while current.id != root.id, remaining > 0 {
            remaining -= 1
            guard let parent = current.parent?.as(ExprSyntax.self), spineChild(of: parent)?.id == current.id else { return false }
            current = parent
        }
        return current.id == root.id
    }

    private func withOptionalChain(_ syntax: ExprSyntax, expected: TypeRef?) throws -> Expr {
        let context = OptionalChainContext(root: syntax)
        chain = context
        defer { chain = nil }
        let body = try expression(syntax)
        chain = nil
        let resultType: TypeRef = isOptional(body.type) ? body.type : .optional(body.type)
        var result = isOptional(body.type)
            ? body
            : Expr(.optionalWrap(body), type: resultType, position: body.position)
        for link in context.links.reversed() {
            result = Expr(.optionalChain(base: link.base, binding: link.binding, body: result), type: resultType, position: body.position)
        }
        return result
    }

    private func optionalChainLink(_ node: OptionalChainingExprSyntax) throws -> Expr {
        let at = position(of: node)
        guard let context = chain else {
            throw failure(.unsupportedSyntax, at: at, item: "optional chain \(text(of: node))")
        }
        let base = try expression(node.expression)
        if let rejection = bindingOptionalAccess(base, at: at) { throw rejection }
        guard case .optional(let wrapped) = solver.shallow(base.type) else {
            if solver.isPoisoned(base.type) { throw ResolveAbort() }
            throw failure(.typeMismatch, at: at, item: "cannot use optional chaining on \(solver.describe(base.type))")
        }
        let binding = Variable(name: "$chain", isMutable: false, type: wrapped, owner: currentFunction)
        chainBases[ObjectIdentifier(binding)] = base
        context.links.append((base, binding))
        return Expr(.variable(binding), type: wrapped, position: at)
    }

    private func arrayLiteral(_ node: ArrayExprSyntax, expected: TypeRef?) throws -> Expr {
        let at = position(of: node)
        var element = solver.fresh()
        var contextual = expected
        while let current = contextual, case .optional(let wrapped) = solver.shallow(current) {
            contextual = wrapped
        }
        if let contextual, case .array(let expectedElement) = solver.shallow(contextual) {
            element = expectedElement
        }
        var isSet = false
        if let contextual, case .sequence(.set, let expectedElement) = solver.shallow(contextual) {
            element = expectedElement
            isSet = true
        }
        var values: [Expr] = []
        values.reserveCapacity(node.elements.count)
        for item in node.elements {
            let value = try expression(item.expression, expected: solver.isUnresolved(element) ? nil : element)
            values.append(try coerce(value, to: element, syntax: item.expression))
        }
        let type = TypeRef.array(element)
        deferredChecks.append(.inferred(type, item: "array literal", position: at))
        let literal = Expr(.arrayLiteral(values), type: type, position: at)
        return isSet ? setLiteral(literal, element: element, at: at) : literal
    }

    func rangeBounds(_ syntax: ExprSyntax) throws -> (lower: Expr, upper: Expr, inclusive: Bool)? {
        guard let sequence = syntax.as(SequenceExprSyntax.self) ?? parenthesizedSequence(syntax) else { return nil }
        guard case .binary(let name, let left, let right, _) = try fold(sequence), name == "..<" || name == "..." else {
            return nil
        }
        let lower = try resolveFolded(left, expected: nil)
        let upper = try resolveFolded(right, expected: lower.type)
        return (lower, upper, name == "...")
    }

    func parenthesizedSequence(_ syntax: ExprSyntax) -> SequenceExprSyntax? {
        guard let tuple = syntax.as(TupleExprSyntax.self), tuple.elements.count == 1, let element = tuple.elements.first,
              element.label == nil else {
            return nil
        }
        return element.expression.as(SequenceExprSyntax.self) ?? parenthesizedSequence(element.expression)
    }

    private func methodValue(_ methods: [FunctionDecl], base: Expr, name: String, at: Int32) throws -> Expr? {
        guard case .variable(let receiver) = base.kind, receiver.name == "self", !receiver.isMutable else { return nil }
        guard methods.count == 1, let method = methods.first else {
            throw failure(.ambiguous, at: at, item: "ambiguous use of method \(name)")
        }
        guard !method.isMutating else {
            throw failure(.unsupportedSyntax, at: at, item: "mutating method \(name) used as a value")
        }
        try rejectInoutFunctionValue(method, at: at)
        guard !method.isThrowing else {
            throw failure(.unsupportedSyntax, at: at, item: "throwing method \(name) used as a value", alternative: "call it inside a closure, as in { try? \(name)() }")
        }
        guard !method.isAsync else {
            throw failure(.asyncContext, at: at, item: "async method \(name) used as a value", alternative: "start it in a task, as in { Task { await \(name)() } }")
        }
        guard method.result != .view else {
            throw failure(.unsupportedMember, at: at, item: "view helper \(name) used as a value", alternative: "use it directly in a view builder")
        }
        let function = FunctionDecl(name: "closure", position: at)
        function.parent = currentFunction
        allFunctions.append(function)
        function.parameters = method.parameters.map { parameter in
            Parameter(
                label: nil,
                variable: Variable(name: parameter.variable.name, isMutable: false, type: parameter.variable.type, owner: function),
                defaultValue: nil
            )
        }
        function.result = method.result
        let outerFunction = currentFunction
        currentFunction = function
        defer { currentFunction = outerFunction }
        recordUse(of: receiver)
        let arguments = function.parameters.map { Expr(.variable($0.variable), type: $0.variable.type, position: at) }
        let call = Expr(.call(method, [base] + arguments), type: method.result, position: at)
        function.body = method.result == .void ? [.expression(call)] : [.returnValue(call, position: at)]
        return Expr(.closure(function), type: function.functionType, position: at)
    }
}
