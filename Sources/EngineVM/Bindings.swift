import EngineBytecode

let boxStorageFunction: Int32 = -1
let projectionStorageFunction: Int32 = -2
let constantStorageFunction: Int32 = -3

struct BindingKey: Hashable {
    let place: UInt64
    let root: ObjectPointer?
    let path: [Int]
}

struct BoundState {
    let root: ObjectPointer?
    let path: [Int]
    let position: Int32
    let kind: ViewArgumentKind
}

struct BindingTarget {
    let root: ObjectPointer
    let path: UnsafeBufferPointer<Int>
    let position: Int32

    var isConstant: Bool {
        storagePointer(root).pointee.function == constantStorageFunction
    }
}

struct BindingLeaf {
    let raw: UnsafeMutablePointer<Int>?
    let refs: UnsafeMutablePointer<Ref>?
    let rawCount: Int
    let refCount: Int

    func fits(raw neededRaw: Int, refs neededRefs: Int) -> Bool {
        neededRaw <= rawCount && neededRefs <= refCount && (neededRaw == 0 || raw != nil) && (neededRefs == 0 || refs != nil)
    }
}

enum LeafLookup {
    case found(BindingLeaf)
    case failed(TrapReason)
}

extension Machine {
    func bindingTarget(_ binding: ObjectPointer) -> BindingTarget? {
        guard binding.pointee.kind == .storage else { return nil }
        let storage = storagePointer(binding)
        guard storage.pointee.function == projectionStorageFunction else {
            return BindingTarget(root: binding, path: UnsafeBufferPointer(start: nil, count: 0), position: 0)
        }
        guard storage.pointee.refCount >= 1, storage.pointee.rawCount >= 3, storage.pointee.rawCount % 2 == 1,
              let root = storage.refSlots[0], root.pointee.kind == .storage else { return nil }
        let storageRaw = storage.rawSlots
        let path = UnsafeBufferPointer(start: storageRaw + 1, count: Int(storage.pointee.rawCount) - 1)
        return BindingTarget(root: root, path: path, position: Int32(truncatingIfNeeded: storageRaw[0]))
    }

    func locateLeaf(_ target: BindingTarget, unique: Bool) -> LeafLookup {
        guard target.root.pointee.kind == .storage else { return .failed(.invalidViewArgument) }
        let storage = storagePointer(target.root)
        var raw: UnsafeMutablePointer<Int>? = storage.rawSlots
        var refs: UnsafeMutablePointer<Ref>? = storage.refSlots
        var rawLimit = Int(storage.pointee.rawCount)
        var refLimit = Int(storage.pointee.refCount)
        let path = target.path
        guard path.count >= 2 else { return .found(BindingLeaf(raw: raw, refs: refs, rawCount: rawLimit, refCount: refLimit)) }
        var step = 0
        while step + 2 < path.count {
            let refOffset = path[step]
            guard refOffset >= 0, refOffset < refLimit, let slot = refs.map({ $0 + refOffset }), let element = slot.pointee,
                  element.pointee.kind == .array else { return .failed(.invalidViewArgument) }
            if unique {
                makeUniqueArray(slot)
                if heap.isOverLimit { return .failed(.memoryLimitExceeded) }
            }
            let array = arrayPointer(slot.pointee)
            let index = path[step + 1]
            guard index >= 0, index < array.pointee.count else { return .failed(.indexOutOfRange) }
            rawLimit = Int(array.pointee.rawStride)
            refLimit = Int(array.pointee.refStride)
            raw = array.pointee.raw.map { $0 + index * rawLimit }
            refs = array.pointee.refs.map { $0 + index * refLimit }
            step += 2
        }
        let rawOffset = path[step]
        let refOffset = path[step + 1]
        guard rawOffset >= 0, refOffset >= 0, rawOffset <= rawLimit, refOffset <= refLimit else { return .failed(.invalidViewArgument) }
        return .found(BindingLeaf(
            raw: raw.map { $0 + rawOffset },
            refs: refs.map { $0 + refOffset },
            rawCount: rawLimit - rawOffset,
            refCount: refLimit - refOffset
        ))
    }

    private func makeUniqueArray(_ slot: UnsafeMutablePointer<Ref>) {
        guard slot.pointee.unsafelyUnwrapped.pointee.referenceCount > 1 else { return }
        chargeCopy(of: arrayPointer(slot.pointee))
        let copy = heap.copyArray(arrayPointer(slot.pointee))
        heap.release(slot.pointee)
        slot.pointee = copy
    }

    @inline(never)
    func performBinding(
        _ instruction: Instruction,
        _ extended: Instruction,
        raw: UnsafeMutablePointer<Int>,
        refs: UnsafeMutablePointer<Ref>,
        offset: Int
    ) -> TrapReason? {
        let a = Int(instruction.a)
        let b = Int(instruction.b)
        let c = Int(instruction.c)
        switch BindingOperation(rawValue: extended.a) {
        case .project:
            return project(into: refs + a, base: refs[b], path: raw + c, count: Int(extended.b), position: positionFor(function: runningFunction, offset: offset))
        case .makeConstant:
            return makeConstant(into: refs + a, raw: raw + b, refs: refs + c, rawCount: Int(extended.b), refCount: Int(extended.c))
        case .read, .take:
            return readBinding(
                refs[c],
                raw: raw + a,
                refs: refs + b,
                rawCount: Int(extended.b),
                refCount: Int(extended.c),
                taking: extended.a == BindingOperation.take.rawValue
            )
        case .store:
            return storeBinding(refs[c], raw: raw + a, refs: refs + b, rawCount: Int(extended.b), refCount: Int(extended.c))
        case .beginAccess, .endAccess:
            return markAccess(refs[c], isBeginning: extended.a == BindingOperation.beginAccess.rawValue)
        case nil:
            return .invalidViewArgument
        }
    }

    private func project(into slot: UnsafeMutablePointer<Ref>, base: Ref, path: UnsafeMutablePointer<Int>, count: Int, position: Int32) -> TrapReason? {
        guard let base, count >= 2, count % 2 == 0, let target = bindingTarget(base) else { return .invalidViewArgument }
        let composed = composedPath(target.path, UnsafeBufferPointer(start: path, count: count))
        let projection = heap.makeStorage(function: projectionStorageFunction, rawCount: composed.count + 1, refCount: 1)
        let storage = storagePointer(projection)
        let storageRaw = storage.rawSlots
        storageRaw[0] = Int(position)
        for (offset, value) in composed.enumerated() {
            storageRaw[offset + 1] = value
        }
        retain(target.root)
        storage.refSlots[0] = target.root
        heap.release(slot.pointee)
        slot.pointee = projection
        return heap.isOverLimit ? .memoryLimitExceeded : nil
    }

    private func composedPath(_ base: UnsafeBufferPointer<Int>, _ added: UnsafeBufferPointer<Int>) -> [Int] {
        guard base.count >= 2 else { return Array(added) }
        var composed = Array(base.dropLast(2))
        let rawOffset = base[base.count - 2]
        let refOffset = base[base.count - 1]
        if added.count == 2 {
            composed.append(rawOffset + added[0])
            composed.append(refOffset + added[1])
            return composed
        }
        composed.append(refOffset + added[0])
        composed.append(contentsOf: added.dropFirst())
        return composed
    }

    private func makeConstant(
        into slot: UnsafeMutablePointer<Ref>,
        raw: UnsafeMutablePointer<Int>,
        refs: UnsafeMutablePointer<Ref>,
        rawCount: Int,
        refCount: Int
    ) -> TrapReason? {
        let constant = heap.makeStorage(function: constantStorageFunction, rawCount: rawCount, refCount: refCount)
        let storage = storagePointer(constant)
        let storageRaw = storage.rawSlots
        for offset in 0..<rawCount {
            storageRaw[offset] = raw[offset]
        }
        let storageRefs = storage.refSlots
        for offset in 0..<refCount {
            retain(refs[offset])
            storageRefs[offset] = refs[offset]
        }
        heap.release(slot.pointee)
        slot.pointee = constant
        return heap.isOverLimit ? .memoryLimitExceeded : nil
    }

    private func readBinding(
        _ binding: Ref,
        raw: UnsafeMutablePointer<Int>,
        refs: UnsafeMutablePointer<Ref>,
        rawCount: Int,
        refCount: Int,
        taking: Bool
    ) -> TrapReason? {
        guard let binding, let target = bindingTarget(binding) else { return .invalidViewArgument }
        if storagePointer(target.root).pointee.modifiedSlots & accessBits(of: target.path, rawCount: rawCount, refCount: refCount) != 0 {
            return .overlappingAccess
        }
        let moves = taking && !target.isConstant
        let leaf: BindingLeaf
        switch locateLeaf(target, unique: moves) {
        case .found(let found): leaf = found
        case .failed(let reason): return reason
        }
        guard leaf.fits(raw: rawCount, refs: refCount) else { return .invalidViewArgument }
        if rawCount > 0 {
            guard let source = leaf.raw else { return .invalidViewArgument }
            raw.update(from: source, count: rawCount)
        }
        if refCount > 0 {
            guard let source = leaf.refs else { return .invalidViewArgument }
            for offset in 0..<refCount {
                let value = source[offset]
                if moves {
                    source[offset] = nil
                } else {
                    retain(value)
                }
                heap.release(refs[offset])
                refs[offset] = value
            }
        }
        return nil
    }

    private func accessBits(of path: UnsafeBufferPointer<Int>, rawCount: Int, refCount: Int) -> UInt64 {
        guard path.count >= 2, path[0] >= 0, path[1] >= 0 else { return .max }
        guard path.count == 2 else { return refSlotAccessBit(path[0]) }
        var bits: UInt64 = 0
        for offset in 0..<rawCount {
            bits |= rawSlotAccessBit(path[0] + offset)
        }
        for offset in 0..<refCount {
            bits |= refSlotAccessBit(path[1] + offset)
        }
        return bits
    }

    private func storeBinding(_ binding: Ref, raw: UnsafeMutablePointer<Int>, refs: UnsafeMutablePointer<Ref>, rawCount: Int, refCount: Int) -> TrapReason? {
        guard let binding, let target = bindingTarget(binding) else { return .invalidViewArgument }
        guard !target.isConstant else { return nil }
        let leaf: BindingLeaf
        switch locateLeaf(target, unique: true) {
        case .found(let found): leaf = found
        case .failed(let reason): return reason
        }
        guard leaf.fits(raw: rawCount, refs: refCount) else { return .invalidViewArgument }
        if rawCount > 0 {
            guard let destination = leaf.raw else { return .invalidViewArgument }
            destination.update(from: raw, count: rawCount)
        }
        if refCount > 0 {
            guard let destination = leaf.refs else { return .invalidViewArgument }
            for offset in 0..<refCount {
                let value = refs[offset]
                retain(value)
                heap.release(destination[offset])
                destination[offset] = value
            }
        }
        return nil
    }

    private func markAccess(_ binding: Ref, isBeginning: Bool) -> TrapReason? {
        guard let binding, let target = bindingTarget(binding) else { return .invalidViewArgument }
        guard !target.isConstant else { return nil }
        let storage = storagePointer(target.root)
        if isBeginning {
            if storage.pointee.isBeingModified { return .overlappingAccess }
            storage.pointee.isBeingModified = true
        } else {
            storage.pointee.isBeingModified = false
        }
        return nil
    }

    public func bindingHolds(_ index: Int, _ value: ViewArgument) -> Bool {
        guard let state = bindings[index], let root = state.root, Self.matches(state.kind, value),
              !storagePointer(root).pointee.isBeingModified else { return false }
        return alreadyHolds(state, value, root: root)
    }

    func writeLeaf(_ state: BoundState, _ value: ViewArgument) -> BindingWrite {
        guard let root = state.root, Self.matches(state.kind, value) else { return .ignored }
        let storage = storagePointer(root)
        guard !storage.pointee.isBeingModified else { return .ignored }
        guard !alreadyHolds(state, value, root: root) else { return .unchanged }
        if let reason = noteWrite(root) {
            return .trapped(MachineTrap(reason: reason, position: state.position))
        }
        let leaf: BindingLeaf
        let lookup = state.path.withUnsafeBufferPointer { path in
            locateLeaf(BindingTarget(root: root, path: path, position: state.position), unique: true)
        }
        flushSliceCharge()
        switch lookup {
        case .found(let found): leaf = found
        case .failed(.memoryLimitExceeded): return .exceededMemory
        case .failed(let reason): return .trapped(MachineTrap(reason: reason, position: state.position))
        }
        let isString = state.kind == .stringBinding
        let isOptional = state.kind == .optionalIntBinding || state.kind == .optionalDoubleBinding || state.kind == .optionalDateBinding
        guard leaf.fits(raw: isString ? 0 : isOptional ? 2 : 1, refs: isString ? 1 : 0) else {
            return .trapped(MachineTrap(reason: .invalidViewArgument, position: state.position))
        }
        switch (state.kind, value) {
        case (.boolBinding, .bool(let flag)):
            leaf.raw?.pointee = flag ? 1 : 0
        case (.intBinding, .int(let number)):
            leaf.raw?.pointee = number
        case (.doubleBinding, .double(let number)):
            leaf.raw?.pointee = Int(Int64(bitPattern: number.bitPattern))
        case (.dateBinding, .double(let seconds)):
            guard abs(seconds) <= 1e12 else { return .ignored }
            leaf.raw?.pointee = Int(Int64(bitPattern: seconds.bitPattern))
        case (.optionalIntBinding, .optionalIntBinding(_, let number)):
            leaf.raw?[0] = number == nil ? 0 : 1
            leaf.raw?[1] = number ?? 0
        case (.optionalDoubleBinding, .optionalDoubleBinding(_, let number)):
            leaf.raw?[0] = number == nil ? 0 : 1
            leaf.raw?[1] = number.map { Int(Int64(bitPattern: $0.bitPattern)) } ?? 0
        case (.optionalDateBinding, .optionalDoubleBinding(_, let seconds)):
            if let seconds, abs(seconds) > 1e12 { return .ignored }
            leaf.raw?[0] = seconds == nil ? 0 : 1
            leaf.raw?[1] = seconds.map { Int(Int64(bitPattern: $0.bitPattern)) } ?? 0
        case (.stringBinding, .string(let text)):
            guard let slot = leaf.refs else { return .ignored }
            let string = heap.makeString(text)
            heap.release(slot.pointee)
            slot.pointee = string
            if heap.isOverLimit { return .exceededMemory }
        default:
            return .ignored
        }
        return .written
    }

    private func alreadyHolds(_ state: BoundState, _ value: ViewArgument, root: ObjectPointer) -> Bool {
        let lookup = state.path.withUnsafeBufferPointer { path in
            locateLeaf(BindingTarget(root: root, path: path, position: state.position), unique: false)
        }
        guard case .found(let leaf) = lookup else { return false }
        switch (state.kind, value) {
        case (.boolBinding, .bool(let flag)):
            return leaf.fits(raw: 1, refs: 0) && leaf.raw?.pointee == (flag ? 1 : 0)
        case (.intBinding, .int(let number)):
            return leaf.fits(raw: 1, refs: 0) && leaf.raw?.pointee == number
        case (.doubleBinding, .double(let number)), (.dateBinding, .double(let number)):
            return leaf.fits(raw: 1, refs: 0) && leaf.raw?.pointee == Int(Int64(bitPattern: number.bitPattern))
        case (.optionalIntBinding, .optionalIntBinding(_, let number)):
            guard leaf.fits(raw: 2, refs: 0), let number else { return leaf.fits(raw: 2, refs: 0) && leaf.raw?[0] == 0 }
            return leaf.raw?[0] == 1 && leaf.raw?[1] == number
        case (.optionalDoubleBinding, .optionalDoubleBinding(_, let number)), (.optionalDateBinding, .optionalDoubleBinding(_, let number)):
            guard leaf.fits(raw: 2, refs: 0), let number else { return leaf.fits(raw: 2, refs: 0) && leaf.raw?[0] == 0 }
            return leaf.raw?[0] == 1 && leaf.raw?[1] == Int(Int64(bitPattern: number.bitPattern))
        case (.stringBinding, .string(let text)):
            guard leaf.fits(raw: 0, refs: 1), let held = leaf.refs?.pointee, held.pointee.kind == .string else { return false }
            return stringValue(held).utf8.elementsEqual(text.utf8)
        default:
            return false
        }
    }

    private static func matches(_ kind: ViewArgumentKind, _ value: ViewArgument) -> Bool {
        switch (kind, value) {
        case (.boolBinding, .bool), (.intBinding, .int), (.doubleBinding, .double), (.dateBinding, .double), (.stringBinding, .string): true
        case (.optionalIntBinding, .optionalIntBinding), (.optionalDoubleBinding, .optionalDoubleBinding), (.optionalDateBinding, .optionalDoubleBinding): true
        default: false
        }
    }
}
