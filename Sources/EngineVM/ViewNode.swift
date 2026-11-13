import EngineBytecode

public enum ViewArgument: Sendable, Equatable {
    case double(Double)
    case int(Int)
    case bool(Bool)
    case string(String)
    case view(ViewNode)
    case views([ViewNode])
    case action(Int)
    case boolBinding(Int, Bool)
    case stringBinding(Int, String)

    public static func == (lhs: ViewArgument, rhs: ViewArgument) -> Bool {
        switch lhs {
        case .double(let left):
            guard case .double(let right) = rhs else { return false }
            return left.bitPattern == right.bitPattern
        case .int(let left):
            guard case .int(let right) = rhs else { return false }
            return left == right
        case .bool(let left):
            guard case .bool(let right) = rhs else { return false }
            return left == right
        case .string(let left):
            guard case .string(let right) = rhs else { return false }
            return left.utf8.elementsEqual(right.utf8)
        case .view(let left):
            guard case .view(let right) = rhs else { return false }
            return left == right
        case .views(let left):
            guard case .views(let right) = rhs else { return false }
            return left == right
        case .action(let left):
            guard case .action(let right) = rhs else { return false }
            return left == right
        case .boolBinding(let leftID, let left):
            guard case .boolBinding(let rightID, let right) = rhs else { return false }
            return leftID == rightID && left == right
        case .stringBinding(let leftID, let left):
            guard case .stringBinding(let rightID, let right) = rhs else { return false }
            return leftID == rightID && left.utf8.elementsEqual(right.utf8)
        }
    }

}

public struct ViewNode: Sendable, Equatable {
    public let api: Int
    public let arguments: [ViewArgument?]

    public init(api: Int, arguments: [ViewArgument?]) {
        self.api = api
        self.arguments = arguments
    }

    private func argument(_ index: Int) -> ViewArgument? {
        index < arguments.count ? arguments[index] : nil
    }

    public func argumentValue(_ index: Int) -> ViewArgument? {
        argument(index)
    }

    public func string(_ index: Int) -> String? {
        if case .string(let value)? = argument(index) { return value }
        return nil
    }

    public func double(_ index: Int) -> Double? {
        switch argument(index) {
        case .double(let value)?: return value
        case .view(let node)? where node.api == unboundedNumberViewAPI: return .infinity
        default: return nil
        }
    }

    public func int(_ index: Int) -> Int? {
        if case .int(let value)? = argument(index) { return value }
        return nil
    }

    public func bool(_ index: Int) -> Bool? {
        if case .bool(let value)? = argument(index) { return value }
        return nil
    }

    public func action(_ index: Int) -> Int {
        if case .action(let value)? = argument(index) { return value }
        return -1
    }

    public func boolBinding(_ index: Int) -> (id: Int, value: Bool)? {
        if case .boolBinding(let id, let value)? = argument(index) { return (id, value) }
        return nil
    }

    public func stringBinding(_ index: Int) -> (id: Int, value: String)? {
        if case .stringBinding(let id, let value)? = argument(index) { return (id, value) }
        return nil
    }

    public func view(_ index: Int) -> ViewNode {
        if case .view(let value)? = argument(index) { return value }
        return ViewNode(api: -1, arguments: [])
    }

    public func views(_ index: Int) -> [ViewNode] {
        if case .views(let value)? = argument(index) { return value }
        return []
    }
}

public enum BindingWrite: Sendable, Equatable {
    case written
    case ignored
    case exceededMemory
}

public enum ProgramEvent: Sendable, Equatable {
    case action(Int)
    case write(Int, ViewArgument)
}
