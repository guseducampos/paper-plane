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
        let keyedRows = api == forEachAPI || api == lazyRowsViewAPI
        var merged: [ViewArgument?]?
        for index in arguments.indices {
            let (argument, same) = Self.sharing(arguments[index], with: old.arguments[index], keyedRows: keyedRows)
            guard !same else { continue }
            if merged == nil {
                merged = old.arguments
            }
            merged?[index] = argument
        }
        guard let merged else { return (old, true) }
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

    private static func sharesElements(_ nodes: [ViewNode], with previous: [ViewNode]) -> Bool {
        nodes.withUnsafeBufferPointer { mine in
            previous.withUnsafeBufferPointer { theirs in mine.baseAddress == theirs.baseAddress }
        }
    }

    private static func sharing(_ nodes: [ViewNode], with previous: [ViewNode]) -> ([ViewNode], Bool) {
        guard nodes.count == previous.count else {
            guard !nodes.isEmpty, !previous.isEmpty else { return (nodes, false) }
            var shared = nodes
            for index in 0..<min(nodes.count, previous.count) {
                shared[index] = nodes[index].sharingUnchangedParts(of: previous[index]).node
            }
            return (shared, false)
        }
        if sharesElements(nodes, with: previous) { return (previous, true) }
        var shared: [ViewNode]?
        for index in nodes.indices {
            let (node, unchanged) = nodes[index].sharingUnchangedParts(of: previous[index])
            guard !unchanged else { continue }
            if shared == nil {
                shared = previous
            }
            shared?[index] = node
        }
        guard let shared else { return (previous, true) }
        return (shared, false)
    }

    private static func sharingRows(_ rows: [ViewNode], with previous: [ViewNode]) -> ([ViewNode], Bool) {
        if rows.count == previous.count, sharesElements(rows, with: previous) {
            return (previous, true)
        }
        guard !rows.isEmpty, !previous.isEmpty else {
            return (rows, rows.isEmpty && previous.isEmpty)
        }
        var earlier: [RowKey: ViewNode]?
        var shared: [ViewNode]? = rows.count == previous.count ? nil : rows
        for index in rows.indices {
            let key = RowKey(rows[index])
            let inPlace = index < previous.count && RowKey(previous[index]) == key
            let match: ViewNode?
            if inPlace {
                match = previous[index]
            } else if let key {
                if earlier == nil {
                    earlier = earlierRows(in: previous)
                }
                match = earlier?[key]
            } else {
                match = nil
            }
            guard let match else {
                if shared == nil {
                    shared = materializeRows(rows, sharingPrefixFrom: previous, count: index)
                }
                continue
            }
            let (row, unchanged) = rows[index].sharingUnchangedParts(of: match)
            if shared == nil {
                if inPlace && unchanged {
                    continue
                }
                shared = materializeRows(rows, sharingPrefixFrom: previous, count: index)
            }
            shared?[index] = row
        }
        guard let shared else { return (previous, true) }
        return (shared, false)
    }

    private static func earlierRows(in previous: [ViewNode]) -> [RowKey: ViewNode] {
        var earlier: [RowKey: ViewNode] = [:]
        earlier.reserveCapacity(previous.count)
        for row in previous {
            if let key = RowKey(row), earlier[key] == nil {
                earlier[key] = row
            }
        }
        return earlier
    }

    private static func materializeRows(_ rows: [ViewNode], sharingPrefixFrom previous: [ViewNode], count: Int) -> [ViewNode] {
        var materialized = rows
        for index in 0..<count {
            materialized[index] = previous[index]
        }
        return materialized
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
