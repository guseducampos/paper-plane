import EngineBytecode
import Foundation

public struct ViewStateSnapshot: Sendable, Equatable {
    public let view: String
    public let state: [String: JSONValue]
}

public struct StateSnapshot: Sendable, Equatable {
    public var views: [ViewStateSnapshot] = []
    public var omitted: [String] = []
    public var isTruncated = false

    public init() {}

    public var json: JSONValue {
        .array(views.map { .object(["view": .string($0.view), "state": .object($0.state)]) })
    }
}

private let maximumSnapshotNesting = 24
private let maximumSnapshotValues = 5_000
private let maximumSnapshotTextBytes = 256 << 10

extension Machine {
    public func stateSnapshot() -> StateSnapshot {
        var snapshot = StateSnapshot()
        var reader = StateReader(nominals: program.nominalStateShapes)
        let described = viewStateBoxes.filter { $0.key.index >= firstDeclaredStateSlot }
        let positions = Dictionary(grouping: described, by: \.key.path)
        for path in positions.keys.sorted() {
            var view = ""
            var state: [String: JSONValue] = [:]
            for (key, box) in (positions[path] ?? []).sorted(by: { $0.key.index < $1.key.index }) {
                let index = key.index - firstDeclaredStateSlot
                guard program.describedStates.indices.contains(index), box != nil else { continue }
                let declared = program.describedStates[index]
                view = declared.view
                reader.hasUnsupportedValue = false
                let storage = storagePointer(box)
                state[declared.name] = reader.value(of: declared.shape, raw: storage.rawSlots, refs: storage.refSlots)
                if reader.hasUnsupportedValue { snapshot.omitted.append("\(declared.view).\(declared.name)") }
            }
            guard !view.isEmpty else { continue }
            snapshot.views.append(ViewStateSnapshot(view: view, state: state))
        }
        snapshot.omitted = Set(snapshot.omitted).sorted()
        snapshot.isTruncated = reader.isTruncated
        return snapshot
    }
}

private struct StateReader {
    let nominals: [NominalStateShape]
    var hasUnsupportedValue = false
    var isTruncated = false
    private var remainingValues = maximumSnapshotValues
    private var remainingTextBytes = maximumSnapshotTextBytes
    private var depth = 0

    init(nominals: [NominalStateShape]) {
        self.nominals = nominals
    }

    mutating func value(of shape: StateShape, raw: UnsafePointer<Int>, refs: UnsafePointer<Ref>) -> JSONValue? {
        guard remainingValues > 0, depth < maximumSnapshotNesting else {
            isTruncated = true
            return nil
        }
        remainingValues -= 1
        depth += 1
        defer { depth -= 1 }
        switch shape {
        case .int: return .integer(raw[0])
        case .double: return number(raw[0])
        case .bool: return .bool(raw[0] != 0)
        case .string: return text(refs[0])
        case .uuid: return .string(uuidString(high: raw[0], low: raw[1]))
        case .date: return date(raw[0])
        case .optional(let wrapped): return raw[0] == 0 ? .null : value(of: wrapped, raw: raw + 1, refs: refs)
        case .array(let element): return array(refs[0], of: element)
        case .dictionary(let key, let value, let offset): return dictionary(refs[0], key: key, value: value, valueOffset: offset)
        case .nominal(let index): return nominal(nominals[index], raw: raw, refs: refs)
        case .unsupported:
            hasUnsupportedValue = true
            return nil
        }
    }

    private func number(_ bits: Int) -> JSONValue {
        let value = doubleValue(bits)
        return value.isFinite ? .number(value) : .null
    }

    private func date(_ bits: Int) -> JSONValue {
        let seconds = doubleValue(bits)
        guard seconds.isFinite, abs(seconds) < 1e11 else { return .null }
        return .string(Date(timeIntervalSinceReferenceDate: seconds).ISO8601Format())
    }

    private mutating func text(_ reference: Ref) -> JSONValue? {
        guard reference != nil else { return .null }
        let value = stringValue(reference)
        guard value.utf8.count <= remainingTextBytes else {
            isTruncated = true
            return nil
        }
        remainingTextBytes -= value.utf8.count
        return .string(value)
    }

    private mutating func members(_ members: [StateMember], raw: UnsafePointer<Int>, refs: UnsafePointer<Ref>) -> JSONValue {
        var values: [String: JSONValue] = [:]
        for member in members {
            values[member.name] = value(of: member.shape, raw: raw + member.offset.raw, refs: refs + member.offset.ref)
        }
        return .object(values)
    }

    private mutating func nominal(_ shape: NominalStateShape, raw: UnsafePointer<Int>, refs: UnsafePointer<Ref>) -> JSONValue? {
        switch shape {
        case .structure(let declared):
            return members(declared, raw: raw, refs: refs)
        case .object(let declared):
            guard refs[0] != nil else { return .null }
            let storage = storagePointer(refs[0])
            return members(declared, raw: storage.rawSlots, refs: storage.refSlots)
        case .enumeration(let cases):
            guard cases.indices.contains(raw[0]) else { return .null }
            let current = cases[raw[0]]
            guard cases.contains(where: { !$0.members.isEmpty }) else { return .string(current.name) }
            return .object([current.name: members(current.members, raw: raw, refs: refs)])
        case .unsupported:
            hasUnsupportedValue = true
            return nil
        }
    }

    private mutating func array(_ reference: Ref, of element: StateShape) -> JSONValue {
        var values: [JSONValue] = []
        forEachElement(of: reference) { reader, raw, refs in
            guard let value = reader.value(of: element, raw: raw, refs: refs) else { return !reader.isTruncated }
            values.append(value)
            return true
        }
        return .array(values)
    }

    private mutating func dictionary(_ reference: Ref, key: StateShape, value: StateShape, valueOffset: DescribedStride) -> JSONValue {
        var named: [String: JSONValue] = [:]
        var pairs: [JSONValue] = []
        forEachElement(of: reference) { reader, raw, refs in
            guard let key = reader.value(of: key, raw: raw, refs: refs),
                  let value = reader.value(of: value, raw: raw + valueOffset.raw, refs: refs + valueOffset.ref) else { return !reader.isTruncated }
            if let name = key.string {
                named[name] = value
            } else {
                pairs.append(.object(["key": key, "value": value]))
            }
            return true
        }
        return pairs.isEmpty ? .object(named) : .array(pairs)
    }

    private mutating func forEachElement(of reference: Ref, _ body: (inout StateReader, UnsafePointer<Int>, UnsafePointer<Ref>) -> Bool) {
        guard reference != nil else { return }
        let array = arrayPointer(reference)
        let rawStride = Int(array.pointee.rawStride)
        let refStride = Int(array.pointee.refStride)
        var noRaw = 0
        var noRef: Ref = nil
        withUnsafePointer(to: &noRaw) { emptyRaw in
            withUnsafePointer(to: &noRef) { emptyRefs in
                for index in 0..<array.pointee.count {
                    let raw = array.pointee.raw.map { UnsafePointer($0 + index * rawStride) } ?? emptyRaw
                    let refs = array.pointee.refs.map { UnsafePointer($0 + index * refStride) } ?? emptyRefs
                    guard body(&self, raw, refs) else { return }
                }
            }
        }
    }
}
