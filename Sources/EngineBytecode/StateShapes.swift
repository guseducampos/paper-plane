public struct DescribedState: Sendable {
    public let view: String
    public let name: String
    public let shape: StateShape

    public init(view: String, name: String, shape: StateShape) {
        self.view = view
        self.name = name
        self.shape = shape
    }
}

public indirect enum StateShape: Sendable, Hashable {
    case int
    case double
    case bool
    case string
    case uuid
    case date
    case array(StateShape)
    case dictionary(key: StateShape, value: StateShape, valueOffset: DescribedStride)
    case optional(StateShape)
    case nominal(Int)
    case unsupported
}

public struct StateMember: Sendable {
    public let name: String
    public let shape: StateShape
    public let offset: DescribedStride

    public init(name: String, shape: StateShape, offset: DescribedStride) {
        self.name = name
        self.shape = shape
        self.offset = offset
    }
}

public struct StateCase: Sendable {
    public let name: String
    public let members: [StateMember]

    public init(name: String, members: [StateMember]) {
        self.name = name
        self.members = members
    }
}

public enum NominalStateShape: Sendable {
    case structure([StateMember])
    case object([StateMember])
    case enumeration([StateCase])
    case unsupported
}

public let firstDeclaredStateSlot = 64
public let maximumDescribedStates = 4_096
