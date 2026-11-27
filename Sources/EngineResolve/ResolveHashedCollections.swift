import EngineDiagnostics
import EngineIR
import SwiftSyntax

let setTypeName = "Set"
let dictionaryTypeName = "Dictionary"
let hashableKeyTypes = "an Int, a Double, a String, a Character, a Bool, a UUID, a Date, an enum without payloads, or a struct or enum that declares Hashable without its own =="

extension Resolver {
    func isSetName(_ name: String) -> Bool {
        name == setTypeName && nominalType(named: name) == nil
    }

    func isDictionaryName(_ name: String) -> Bool {
        name == dictionaryTypeName && nominalType(named: name) == nil
    }

    func setType(of element: TypeRef) -> TypeRef {
        .sequence(.set, element)
    }

    func dictionaryType(key: TypeRef, value: TypeRef) -> TypeRef {
        .sequence(.dictionary, .structure(keyValuePair(key: key, value: value)))
    }

    func keyValuePair(key: TypeRef, value: TypeRef) -> StructDecl {
        let cacheKey = TypeRef.function(parameters: [solver.shallow(key)], result: solver.shallow(value))
        let isResolved = !solver.isUnresolved(cacheKey)
        if isResolved, let existing = keyValuePairStructures[cacheKey] {
            return existing
        }
        let structure = StructDecl(name: "(key:value:)")
        structure.fields = [
            StructField(name: "key", isMutable: false, type: key, hasDefault: false),
            StructField(name: "value", isMutable: true, type: value, hasDefault: false),
        ]
        members[ObjectIdentifier(structure)] = NominalMembers()
        structuresKeptAliveForTheirIdentifiers.append(structure)
        pairStructureIDs.insert(ObjectIdentifier(structure))
        solver.keyValuePairs.insert(ObjectIdentifier(structure))
        if isResolved {
            keyValuePairStructures[cacheKey] = structure
        }
        return structure
    }

    func dictionaryParts(_ type: TypeRef) -> (key: TypeRef, value: TypeRef, pair: StructDecl)? {
        guard case .sequence(.dictionary, let pairType) = solver.shallow(type), case .structure(let pair) = solver.shallow(pairType),
              pair.fields.count == 2 else {
            return nil
        }
        return (pair.fields[0].type, pair.fields[1].type, pair)
    }

    func tupleResult(named name: String, fields: [(String, TypeRef)]) -> StructDecl {
        let key = name + fields.map { solver.describe($0.1) + "#" + specializationKey($0.1) }.joined(separator: ",")
        if fields.allSatisfy({ !solver.isUnresolved($0.1) }), let existing = tupleResultStructures[key] {
            return existing
        }
        let structure = StructDecl(name: name)
        structure.fields = fields.map { StructField(name: $0.0, isMutable: false, type: $0.1, hasDefault: false) }
        members[ObjectIdentifier(structure)] = NominalMembers()
        structuresKeptAliveForTheirIdentifiers.append(structure)
        tupleStructureIDs.insert(ObjectIdentifier(structure))
        if fields.allSatisfy({ !solver.isUnresolved($0.1) }) {
            tupleResultStructures[key] = structure
        }
        return structure
    }

    func requireHashableKey(_ type: TypeRef, owner: String, at: Int32) {
        deferredChecks.append(.hashableKey(type, item: owner, position: at))
    }

    func checkHashableKey(_ type: TypeRef, owner: String, at: Int32) {
        guard !solver.isPoisoned(type) else { return }
        if isHashableKey(type) { return }
        report(.unsupportedType, at: at, item: "\(owner) of type \(solver.describe(type))", alternative: "use \(hashableKeyTypes)")
    }

    func isHashableKey(_ type: TypeRef) -> Bool {
        switch solver.shallow(type) {
        case .int, .double, .string, .character, .substring, .bool, .uuid, .date:
            return true
        case .enumeration(let enumeration) where !enumeration.hasPayloads:
            return true
        case .enumeration(let enumeration):
            return isSynthesizedHashable(.enumeration(enumeration), identity: ObjectIdentifier(enumeration))
        case .structure(let structure):
            return isSynthesizedHashable(.structure(structure), identity: ObjectIdentifier(structure))
        default:
            return false
        }
    }

    func hashedIndex(in elements: Expr, element: TypeRef, of needle: Expr, keyed: Bool, at: Int32) -> Expr {
        if let kind = nativeKeyKind(needle.type) {
            return library(.findElement, [integerConstant(kind, at: at), elements, needle], .int, at: at)
        }
        let locals = LoopLocals(resolver: self, at: at)
        let array = locals.variable("$elements", .array(element), mutable: false)
        let target = locals.variable("$needle", needle.type, mutable: false)
        let index = locals.variable("$index", .int)
        let found = locals.variable("", .int)
        let loop = JumpTarget()
        let item = Expr(.subscriptGet(locals.read(array), locals.read(index)), type: element, position: at)
        let compared = keyed ? Expr(.field(item, 0), type: needle.type, position: at) : item
        let matches = Expr(.comparison(.equal, compared, locals.read(target)), type: .bool, position: at)
        let count = Expr(.builtin(.arrayCount, [locals.read(array)]), type: .int, position: at)
        let inRange = Expr(.comparison(.less, locals.read(index), count), type: .bool, position: at)
        let body: [Stmt] = [
            .ifElse([.boolean(matches)], then: [locals.assign(found, locals.read(index)), .breakTo(loop)], otherwise: []),
            .compoundAssign(.add, target: locals.read(index), value: locals.integer(1), position: at),
        ]
        return locals.value([
            .declare(array, elements),
            .declare(target, needle),
            locals.assign(found, locals.integer(-1)),
            .declare(index, locals.integer(0)),
            .whileLoop([.boolean(inRange)], body: body, target: loop),
        ], result: found)
    }

    func retyped(_ array: Expr, as type: TypeRef) -> Expr {
        let locals = LoopLocals(resolver: self, at: array.position)
        let result = locals.variable("", array.type)
        let value = locals.value([locals.assign(result, array)], result: result)
        return Expr(value.kind, type: type, position: array.position)
    }

    private func nativeKeyKind(_ type: TypeRef) -> Int? {
        switch solver.shallow(type) {
        case .int, .bool: 0
        case .enumeration(let enumeration) where !enumeration.hasPayloads: 0
        case .double, .date: 1
        case .string, .character, .substring: 2
        case .uuid: 3
        default: nil
        }
    }

    func isAbsent(_ index: Expr, at: Int32) -> Expr {
        Expr(.comparison(.equal, index, integerConstant(-1, at: at)), type: .bool, position: at)
    }

    func isPresent(_ index: Expr, at: Int32) -> Expr {
        Expr(.comparison(.notEqual, index, integerConstant(-1, at: at)), type: .bool, position: at)
    }

    func uniqueElements(of source: Expr, element: TypeRef, at: Int32) -> Expr {
        let locals = LoopLocals(resolver: self, at: at)
        let result = locals.variable("", .array(element))
        let item = locals.variable("$item", element, mutable: false)
        let append = Expr(.builtin(.arrayAppend, [locals.read(result), locals.read(item)]), type: .void, position: at)
        let missing = isAbsent(hashedIndex(in: locals.read(result), element: element, of: locals.read(item), keyed: false, at: at), at: at)
        let value = locals.value([
            locals.assign(result, Expr(.arrayLiteral([]), type: .array(element), position: at)),
            .forArray(item, array: source, body: [.ifElse([.boolean(missing)], then: [.expression(append)], otherwise: [])], target: JumpTarget()),
        ], result: result)
        return Expr(value.kind, type: setType(of: element), position: at)
    }

    func isStablePlace(_ place: Expr) -> Bool {
        switch place.kind {
        case .variable:
            true
        case .field(let base, _), .stateValue(let base), .bindingValue(let base):
            isStablePlace(base)
        case .subscriptGet(let base, let index):
            isStablePlace(base) && isStableIndex(index)
        default:
            false
        }
    }

    private func isStableIndex(_ index: Expr) -> Bool {
        switch index.kind {
        case .integerLiteral, .variable: true
        case .field(let base, _): isStableIndex(base)
        default: false
        }
    }

    func requireStablePlace(_ place: Expr, item: String, at: Int32, writesOnce: Bool = false) throws {
        guard isStablePlace(place) else {
            throw failure(.unsupportedSyntax, at: at, item: "\(item) on a place whose index is computed", alternative: "copy the collection into a variable, change it, and assign it back")
        }
        if !writesOnce, let field = observedField(onPathTo: place) {
            throw failure(
                .unsupportedSyntax,
                at: at,
                item: "\(item) through \(field.name), which has willSet or didSet, because the engine changes a Set or Dictionary in steps that would run them a different number of times than Swift",
                alternative: "copy it into a local var, change the copy, and assign it back, as in var copy = \(field.name); copy.insert(value); \(field.name) = copy"
            )
        }
    }

    func sequenceArgument(_ argument: CallArgument, element: TypeRef, name: String) throws -> Expr {
        let value = try expression(argument.value, expected: .array(element))
        if solver.isPoisoned(value.type) { throw ResolveAbort() }
        guard let source = iterableArray(value), solver.unify(source.element, element) else {
            throw failure(
                .typeMismatch,
                at: position(of: argument.value),
                item: "\(name) argument of type \(solver.describe(value.type)), expected a sequence of \(solver.describe(element))"
            )
        }
        return source.array
    }
}
