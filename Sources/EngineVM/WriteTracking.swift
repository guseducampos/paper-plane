import EngineBytecode

public let maximumAnimationGroups = 6
let maximumDistinctTransactions = 8

struct StorageSnapshot {
    var raw: [Int]
    var refs: [Ref]
    var refsMovedOut: [Int] = []

    func filling(movedOutFrom final: StorageSnapshot?) -> StorageSnapshot {
        guard !refsMovedOut.isEmpty, let final else { return self }
        var filled = self
        for index in refsMovedOut where final.refs.indices.contains(index) {
            filled.refs[index] = final.refs[index]
        }
        filled.refsMovedOut = []
        return filled
    }
}

struct WrittenStorage {
    let object: ObjectPointer
    var before: [(group: Int, contents: StorageSnapshot)]
    var final: StorageSnapshot?
}

struct WriteTracking {
    var isTracking = false
    var isArmed = false
    var transactions: [BatchTransaction] = [.plain]
    var outerScopes: [Int] = []
    var current = 0
    var groups: [Int] = []
    var storageIndexes: [ObjectPointer: Int] = [:]
    var storages: [WrittenStorage] = []
    var savedWords = 0
    var lastAnimation: (object: ObjectPointer, index: Int)?
    var observableAccesses: [ObjectPointer] = []

    var opensANewGroup: Bool {
        guard let last = groups.last else { return true }
        return current != last && groups.count < maximumAnimationGroups
    }

    mutating func rearm() {
        isArmed = isTracking && (opensANewGroup || groups.count > 1)
    }

    mutating func index(of transaction: BatchTransaction) -> Int {
        if let found = transactions.firstIndex(of: transaction) { return found }
        guard transactions.count < maximumDistinctTransactions else { return transactions.count - 1 }
        transactions.append(transaction)
        return transactions.count - 1
    }
}

extension Machine {
    public func beginWriteTracking() {
        releaseWriteLog()
        writeTracking.isTracking = true
        writeTracking.rearm()
    }

    public func resetTransactionScope() {
        writeTracking.outerScopes = []
        writeTracking.current = 0
        writeTracking.rearm()
    }

    public func finishWriteTracking() -> [BatchTransaction] {
        writeTracking.isTracking = false
        writeTracking.isArmed = false
        writeTracking.outerScopes = []
        writeTracking.current = 0
        for index in writeTracking.storages.indices {
            writeTracking.storages[index].final = snapshot(writeTracking.storages[index].object)
        }
        return writeTracking.groups.map { writeTracking.transactions[$0] }
    }

    public func applyState(afterGroup group: Int) {
        for storage in writeTracking.storages {
            guard let contents = storage.before.first(where: { $0.group > group })?.contents ?? storage.final else { continue }
            restore(storage.object, to: contents.filling(movedOutFrom: storage.final))
        }
    }

    public func applyFinalState() {
        for storage in writeTracking.storages {
            guard let final = storage.final else { continue }
            restore(storage.object, to: final)
        }
    }

    public func releaseWriteLog() {
        for storage in writeTracking.storages {
            for entry in storage.before {
                entry.contents.refs.forEach { heap.release($0) }
            }
            storage.final?.refs.forEach { heap.release($0) }
            heap.release(storage.object)
        }
        heap.release(writeTracking.lastAnimation?.object)
        writeTracking.observableAccesses.forEach { heap.release($0) }
        writeTracking = WriteTracking()
    }

    func beginAnimationScope(_ transaction: BatchTransaction) {
        enterScope(writeTracking.index(of: transaction))
    }

    func beginAnimationScope(animation object: ObjectPointer) -> TrapReason? {
        if let last = writeTracking.lastAnimation, isSameValue(object, last.object, depth: 0) {
            enterScope(last.index)
            return nil
        }
        guard let animation = valueNode(object) else { return viewTreeProblem ?? .invalidViewArgument }
        let index = writeTracking.index(of: .animation(animation))
        guard writeTracking.isTracking else {
            enterScope(index)
            return nil
        }
        retain(object)
        heap.release(writeTracking.lastAnimation?.object)
        writeTracking.lastAnimation = (object, index)
        enterScope(index)
        return nil
    }

    private func enterScope(_ index: Int) {
        writeTracking.outerScopes.append(writeTracking.current)
        writeTracking.current = index
        writeTracking.rearm()
    }

    private func isSameValue(_ first: ObjectPointer, _ second: ObjectPointer, depth: Int) -> Bool {
        if first == second { return true }
        guard depth < 32, first.pointee.kind == second.pointee.kind else { return false }
        switch first.pointee.kind {
        case .string:
            return stringValue(first) == stringValue(second)
        case .array:
            return false
        case .storage:
            let a = storagePointer(first).pointee
            let b = storagePointer(second).pointee
            guard a.function == b.function, a.rawCount == b.rawCount, a.refCount == b.refCount else { return false }
            for offset in 0..<Int(a.rawCount) where a.raw[offset] != b.raw[offset] {
                return false
            }
            for offset in 0..<Int(a.refCount) {
                switch (a.refs[offset], b.refs[offset]) {
                case (nil, nil): continue
                case (let left?, let right?) where isSameValue(left, right, depth: depth + 1): continue
                default: return false
                }
            }
            return true
        }
    }

    func endAnimationScope() {
        writeTracking.current = writeTracking.outerScopes.popLast() ?? 0
        writeTracking.rearm()
    }

    @inline(never)
    func noteOpenObservableAccess(_ reference: Ref) {
        guard writeTracking.isTracking, let object = writtenStorage(reference),
              !writeTracking.observableAccesses.contains(object), writeTracking.observableAccesses.count < maximumAnimationGroups * 16 else { return }
        retain(object)
        writeTracking.observableAccesses.append(object)
    }

    func noteWrite(_ reference: Ref) -> TrapReason? {
        guard writeTracking.isArmed else { return nil }
        return noteArmedWrite(reference)
    }

    @inline(never)
    func noteArmedWrite(_ reference: Ref) -> TrapReason? {
        guard let object = writtenStorage(reference) else { return nil }
        if writeTracking.opensANewGroup {
            if !writeTracking.groups.isEmpty, storagePointer(object).pointee.function == objectStorageFunction,
               writeTracking.observableAccesses.contains(where: { storagePointer($0).pointee.modifiedSlots != 0 }) {
                return .observableChangedDuringAnimation
            }
            writeTracking.groups.append(writeTracking.current)
        }
        if writeTracking.groups.count > 1 {
            recordContentsBeforeTheWrite(object, group: writeTracking.groups.count - 1)
        }
        writeTracking.rearm()
        return writeTracking.savedWords > maximumAnimationSnapshotWords ? .animationSnapshotsTooLarge : nil
    }

    private func writtenStorage(_ reference: Ref) -> ObjectPointer? {
        guard let reference, reference.pointee.kind == .storage else { return nil }
        let storage = storagePointer(reference)
        switch storage.pointee.function {
        case constantStorageFunction:
            return nil
        case projectionStorageFunction:
            guard storage.pointee.refCount >= 1, let root = storage.pointee.refs[0], root.pointee.kind == .storage,
                  storagePointer(root).pointee.function != constantStorageFunction else { return nil }
            return root
        default:
            return reference
        }
    }

    private func recordContentsBeforeTheWrite(_ object: ObjectPointer, group: Int) {
        if let index = writeTracking.storageIndexes[object] {
            guard writeTracking.storages[index].before.last?.group != group else { return }
            writeTracking.storages[index].before.append((group, snapshot(object)))
            return
        }
        retain(object)
        writeTracking.storageIndexes[object] = writeTracking.storages.count
        writeTracking.storages.append(WrittenStorage(object: object, before: [(group, snapshot(object))], final: nil))
    }

    private func snapshot(_ object: ObjectPointer) -> StorageSnapshot {
        let storage = storagePointer(object)
        writeTracking.savedWords += Int(storage.pointee.rawCount) + Int(storage.pointee.refCount) + 1
        let raw = Array(UnsafeBufferPointer(start: storage.pointee.raw, count: Int(storage.pointee.rawCount)))
        let refs = Array(UnsafeBufferPointer(start: storage.pointee.refs, count: Int(storage.pointee.refCount)))
        refs.forEach { retain($0) }
        let accessed = storage.pointee.modifiedSlots
        let movedOut = accessed == 0 ? [] : refs.indices.filter { refs[$0] == nil && accessed & refSlotAccessBit($0) != 0 }
        return StorageSnapshot(raw: raw, refs: refs, refsMovedOut: movedOut)
    }

    private func restore(_ object: ObjectPointer, to contents: StorageSnapshot) {
        let storage = storagePointer(object)
        guard contents.raw.count == Int(storage.pointee.rawCount), contents.refs.count == Int(storage.pointee.refCount) else { return }
        for (offset, value) in contents.raw.enumerated() {
            storage.pointee.raw[offset] = value
        }
        for (offset, value) in contents.refs.enumerated() {
            retain(value)
            heap.release(storage.pointee.refs[offset])
            storage.pointee.refs[offset] = value
        }
    }
}
