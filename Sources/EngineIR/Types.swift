public struct TypeVariable: Hashable, Sendable {
    public let index: Int

    public init(index: Int) {
        self.index = index
    }
}

public indirect enum TypeRef: Hashable {
    case int
    case double
    case bool
    case string
    case uuid
    case date
    case void
    case array(TypeRef)
    case optional(TypeRef)
    case function(parameters: [TypeRef], result: TypeRef)
    case structure(StructDecl)
    case enumeration(EnumDecl)
    case variable(TypeVariable)
    case view
    case stateBox(TypeRef)
    case swiftUIValue(String)
    case substring
    case character
    case sequence(SequenceKind, TypeRef)
    case range(closed: Bool)
}

public enum SequenceKind: Hashable, Sendable {
    case arraySlice
    case reversed
    case indexSet
    case set
    case dictionary
    case dictionaryKeys
    case dictionaryValues
}

public enum AccessRank: Int, Comparable, Sendable {
    case `private` = 0
    case `fileprivate` = 1
    case `internal` = 2
    case `public` = 3

    public static func < (lhs: AccessRank, rhs: AccessRank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public final class StructField {
    public let name: String
    public let isMutable: Bool
    public var type: TypeRef
    public let hasDefault: Bool
    public var defaultValue: Expr?
    public var isPrivate = false
    public var accessRank = AccessRank.internal
    public var isStateBox = false
    public var isBinding = false
    public var isFocusState = false
    public var storedSettingKey: String?
    public var isBindable = false
    public var observers: PropertyObservers?

    public init(name: String, isMutable: Bool, type: TypeRef, hasDefault: Bool) {
        self.name = name
        self.isMutable = isMutable
        self.type = type
        self.hasDefault = hasDefault
    }
}

public final class PropertyObservers {
    public var willSetFunction: FunctionDecl?
    public var didSetFunction: FunctionDecl?
    public var didSetReadsOldValue = true
    public var firesForOwnWrites = false

    public init() {}

    public var modifiesInPlace: Bool {
        willSetFunction == nil && !didSetReadsOldValue
    }

    public var functions: [FunctionDecl] {
        [willSetFunction, didSetFunction].compactMap { $0 }
    }
}

public struct OrderingFunctions {
    public let less: FunctionDecl
    public let greater: FunctionDecl
    public let lessOrEqual: FunctionDecl
    public let greaterOrEqual: FunctionDecl

    public init(less: FunctionDecl, greater: FunctionDecl, lessOrEqual: FunctionDecl, greaterOrEqual: FunctionDecl) {
        self.less = less
        self.greater = greater
        self.lessOrEqual = lessOrEqual
        self.greaterOrEqual = greaterOrEqual
    }

    public func function(for comparison: ComparisonOperator) -> FunctionDecl? {
        switch comparison {
        case .less: less
        case .greater: greater
        case .lessOrEqual: lessOrEqual
        case .greaterOrEqual: greaterOrEqual
        case .equal, .notEqual: nil
        }
    }
}

public enum DeclaredEquality: Sendable {
    case none
    case synthesized
    case custom
}

public final class StructDecl: Hashable {
    public let name: String
    public var printedName: String?
    public var fields: [StructField] = []
    public var equality: FunctionDecl?
    public var declaredEquality = DeclaredEquality.none
    public var ordering: OrderingFunctions?
    public var classStorage: StructDecl?
    public var isObjectStorage = false
    public var isObservable = false
    public var tracksWrites = false
    public var isMainActor = false
    public var environmentKey = 0

    public init(name: String) {
        self.name = name
    }

    public var isClass: Bool {
        classStorage != nil
    }

    public static func == (lhs: StructDecl, rhs: StructDecl) -> Bool {
        lhs === rhs
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}

public struct EnumPayloadField {
    public let label: String?
    public let type: TypeRef

    public init(label: String?, type: TypeRef) {
        self.label = label
        self.type = type
    }
}

public final class EnumCaseDecl {
    public let name: String
    public let index: Int
    public var payload: [EnumPayloadField]

    public init(name: String, index: Int, payload: [EnumPayloadField]) {
        self.name = name
        self.index = index
        self.payload = payload
    }
}

public final class EnumDecl: Hashable {
    public let name: String
    public var printedName: String?
    public var cases: [EnumCaseDecl] = []
    public var equality: FunctionDecl?
    public var declaredEquality = DeclaredEquality.none
    public var ordering: OrderingFunctions?
    public var isExistentialError = false
    public var isProtocolExistential = false

    public init(name: String) {
        self.name = name
    }

    public var hasPayloads: Bool {
        isProtocolExistential || cases.contains { !$0.payload.isEmpty }
    }

    public static func == (lhs: EnumDecl, rhs: EnumDecl) -> Bool {
        lhs === rhs
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}

public struct DeclaredState {
    public let view: StructDecl
    public let field: StructField

    public init(view: StructDecl, field: StructField) {
        self.view = view
        self.field = field
    }
}
