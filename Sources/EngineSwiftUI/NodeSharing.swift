import EngineBytecode
import EngineVM

private let forEachAPI = -4

enum RowKey: Hashable {
    case number(Int)
    case text(String)

    init?(_ row: ViewNode) {
        switch row.arguments.first {
        case .int(let number)??: self = .number(number)
        case .string(let text)??: self = .text(text)
        default: return nil
        }
    }
}

extension ViewNode {
    public func sharingUnchangedParts(of old: ViewNode) -> (node: ViewNode, isUnchanged: Bool) {
        guard api == old.api, arguments.count == old.arguments.count else { return (self, false) }
        if sharesArguments(with: old) { return (old, true) }
        var merged = arguments
        var isUnchanged = true
        for index in arguments.indices {
            let (argument, same) = Self.sharing(arguments[index], with: old.arguments[index], keyedRows: api == forEachAPI || api == lazyRowsViewAPI)
            merged[index] = argument
            isUnchanged = isUnchanged && same
        }
        if isUnchanged { return (old, true) }
        return (ViewNode(api: api, arguments: merged), false)
    }

    private static func sharing(_ new: ViewArgument?, with old: ViewArgument?, keyedRows: Bool) -> (ViewArgument?, Bool) {
        switch (new, old) {
        case (.view(let node)?, .view(let previous)?):
            let (shared, same) = node.sharingUnchangedParts(of: previous)
            return (same ? old : .view(shared), same)
        case (.views(let nodes)?, .views(let previous)?):
            let (shared, same) = keyedRows ? sharingRows(nodes, with: previous) : sharing(nodes, with: previous)
            return (same ? old : .views(shared), same)
        default:
            let same = new == old
            return (same ? old : new, same)
        }
    }

    private func sharesArguments(with old: ViewNode) -> Bool {
        arguments.withUnsafeBufferPointer { mine in
            old.arguments.withUnsafeBufferPointer { theirs in mine.baseAddress == theirs.baseAddress }
        }
    }

    private static func sharing(_ nodes: [ViewNode], with previous: [ViewNode]) -> ([ViewNode], Bool) {
        var shared = nodes
        var same = nodes.count == previous.count
        for index in nodes.indices where index < previous.count {
            let (node, unchanged) = nodes[index].sharingUnchangedParts(of: previous[index])
            shared[index] = node
            same = same && unchanged
        }
        return (shared, same)
    }

    private static func sharingRows(_ rows: [ViewNode], with previous: [ViewNode]) -> ([ViewNode], Bool) {
        var earlier: [RowKey: ViewNode] = [:]
        for row in previous {
            if let key = RowKey(row), earlier[key] == nil {
                earlier[key] = row
            }
        }
        var shared = rows
        var same = rows.count == previous.count
        for index in rows.indices {
            let key = RowKey(rows[index])
            let inPlace = index < previous.count && RowKey(previous[index]) == key
            guard let match = inPlace ? previous[index] : key.flatMap({ earlier[$0] }) else {
                same = false
                continue
            }
            let (row, unchanged) = rows[index].sharingUnchangedParts(of: match)
            shared[index] = row
            same = same && inPlace && unchanged
        }
        return (shared, same)
    }

    public func boundValue(_ id: Int) -> ViewArgument? {
        for argument in arguments {
            switch argument {
            case .boolBinding(id, let value)?: return .bool(value)
            case .stringBinding(id, let value)?: return .string(value)
            case .intBinding(id, let value)?: return .int(value)
            case .doubleBinding(id, let value)?: return .double(value)
            case .optionalIntBinding(id, let value)?: return .optionalIntBinding(id, value)
            case .optionalDoubleBinding(id, let value)?: return .optionalDoubleBinding(id, value)
            case .view(let child)?:
                if let value = child.boundValue(id) { return value }
            case .views(let children)?:
                for child in children {
                    if let value = child.boundValue(id) { return value }
                }
            default: continue
            }
        }
        return nil
    }
}
