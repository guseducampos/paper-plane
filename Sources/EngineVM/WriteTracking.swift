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

    var armsWriteNotes: Bool {
        isTracking && (opensANewGroup || groups.count > 1 || !observableAccesses.isEmpty)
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
        rearmWriteNotes()
    }

    public func resetTransactionScope() {
        writeTracking.outerScopes = []
        writeTracking.current = 0
        rearmWriteNotes()
    }

    public func suspendWriteTracking() {
        writeTracking.isTracking = false
        writeNotesAreArmed = false
    }

    public func resumeWriteTracking() {
        writeTracking.isTracking = true
        resetTransactionScope()
    }

    public var animationGroups: [BatchTransaction] {
        writeTracking.groups.map { writeTracking.transactions[$0] }
    }

    public func finishWriteTracking() -> [BatchTransaction] {
        writeTracking.isTracking = false
        writeNotesAreArmed = false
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
        heap.release(writeTracking.lastAnimation?.object)
        writeTracking.observableAccesses.forEach { heap.release($0) }
        writeTracking = WriteTracking()
        writeNotesAreArmed = false
    }

    func rearmWriteNotes() {
        writeNotesAreArmed = writeTracking.armsWriteNotes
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
        rearmWriteNotes()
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
            let aStorage = storagePointer(first)
            let bStorage = storagePointer(second)
            let a = aStorage.pointee
            let b = bStorage.pointee
            guard a.function == b.function, a.rawCount == b.rawCount, a.refCount == b.refCount else { return false }
            let aRaw = aStorage.rawSlots
            let bRaw = bStorage.rawSlots
            for offset in 0..<Int(a.rawCount) where aRaw[offset] != bRaw[offset] {
                return false
            }
            let aRefs = aStorage.refSlots
            let bRefs = bStorage.refSlots
            for offset in 0..<Int(a.refCount) {
                switch (aRefs[offset], bRefs[offset]) {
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
        rearmWriteNotes()
    }

    @inline(never)
    func noteOpenObservableAccess(_ reference: Ref) {
        guard writeTracking.isTracking, let object = writtenStorage(reference) else { return }
        var open: [ObjectPointer] = []
        for entry in writeTracking.observableAccesses {
            if storagePointer(entry).pointee.modifiedSlots != 0, entry != object {
                open.append(entry)
            } else {
                heap.release(entry)
            }
        }
        retain(object)
        open.append(object)
        writeTracking.observableAccesses = open
        rearmWriteNotes()
    }

    private var anObservableAccessIsOpen: Bool {
        writeTracking.observableAccesses.contains { storagePointer($0).pointee.modifiedSlots != 0 }
    }

    func noteWrite(_ reference: Ref) -> TrapReason? {
        guard writeNotesAreArmed else { return nil }
        return noteArmedWrite(reference)
    }

    @inline(never)
    func noteArmedWrite(_ reference: Ref) -> TrapReason? {
        guard let object = writtenStorage(reference) else { return nil }
        if storagePointer(object).pointee.function == objectStorageFunction, anObservableAccessIsOpen {
            return .observableChangedDuringAnotherChange
        }
        if writeTracking.opensANewGroup {
            writeTracking.groups.append(writeTracking.current)
        }
        if writeTracking.groups.count > 1 {
            guard storagePointer(object).pointee.modifiedSlots == 0 else { return .observableChangedDuringAnotherChange }
            recordContentsBeforeTheWrite(object, group: writeTracking.groups.count - 1)
        }
        rearmWriteNotes()
        return writeTracking.savedWords > maximumAnimationSnapshotWords ? .animationSnapshotsTooLarge : nil
    }

    private func writtenStorage(_ reference: Ref) -> ObjectPointer? {
        guard let reference, reference.pointee.kind == .storage else { return nil }
        let storage = storagePointer(reference)
        switch storage.pointee.function {
        case constantStorageFunction:
            return nil
        case projectionStorageFunction:
            guard storage.pointee.refCount >= 1, let root = storage.refSlots[0], root.pointee.kind == .storage,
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
        let raw = Array(UnsafeBufferPointer(start: storage.rawSlots, count: Int(storage.pointee.rawCount)))
        let refs = Array(UnsafeBufferPointer(start: storage.refSlots, count: Int(storage.pointee.refCount)))
        refs.forEach { retain($0) }
        return StorageSnapshot(raw: raw, refs: refs)
    }

    private func restore(_ object: ObjectPointer, to contents: StorageSnapshot) {
        let storage = storagePointer(object)
        guard contents.raw.count == Int(storage.pointee.rawCount), contents.refs.count == Int(storage.pointee.refCount) else { return }
        let storageRaw = storage.rawSlots
        for (offset, value) in contents.raw.enumerated() {
            storageRaw[offset] = value
        }
        let storageRefs = storage.refSlots
        for (offset, value) in contents.refs.enumerated() {
            retain(value)
            heap.release(storageRefs[offset])
            storageRefs[offset] = value
        }
    }
}
