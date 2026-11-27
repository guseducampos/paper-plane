import EngineBytecode

public let maximumAnimationGroups = 6
let maximumDistinctTransactions = 8

struct StorageSnapshot {
    var raw: [Int]
    var refs: [Ref]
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
            restore(storage.object, to: contents)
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
        writeTracking = WriteTracking()
    }

    func beginAnimationScope(_ transaction: BatchTransaction) {
        writeTracking.outerScopes.append(writeTracking.current)
        writeTracking.current = writeTracking.index(of: transaction)
        writeTracking.rearm()
    }

    func endAnimationScope() {
        writeTracking.current = writeTracking.outerScopes.popLast() ?? 0
        writeTracking.rearm()
    }

    func noteWrite(_ reference: Ref) {
        guard writeTracking.isArmed else { return }
        noteArmedWrite(reference)
    }

    @inline(never)
    private func noteArmedWrite(_ reference: Ref) {
        guard let object = writtenStorage(reference) else { return }
        if writeTracking.opensANewGroup {
            writeTracking.groups.append(writeTracking.current)
        }
        if writeTracking.groups.count > 1 {
            recordContentsBeforeTheWrite(object, group: writeTracking.groups.count - 1)
        }
        writeTracking.rearm()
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
        let raw = Array(UnsafeBufferPointer(start: storage.pointee.raw, count: Int(storage.pointee.rawCount)))
        let refs = Array(UnsafeBufferPointer(start: storage.pointee.refs, count: Int(storage.pointee.refCount)))
        refs.forEach { retain($0) }
        return StorageSnapshot(raw: raw, refs: refs)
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
