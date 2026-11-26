import EngineBytecode

extension Machine {
    func performArrayOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .arrayPrefix, .arraySuffix, .arrayDropFirst, .arrayDropLast:
            return sliceArray(operation, registers)
        case .arrayReversed:
            let source = arrayPointer(registers.refs[0])
            let count = source.pointee.count
            replace(registers.resultRefs, with: copiedElements(of: source, indices: (0..<count).reversed()))
        case .arrayConcat:
            return concatenateArrays(registers)
        case .arrayShuffle:
            shuffleArray(registers.place)
        case .arraySwapAt:
            return swapElements(registers)
        case .arrayRemoveFirst, .arrayRemoveLast:
            return removeElements(fromStart: operation == .arrayRemoveFirst, registers)
        case .rangeArray:
            return makeRangeArray(registers)
        case .arrayAppendContents:
            return appendContents(registers)
        case .arrayRepeating:
            return makeRepeatingArray(registers)
        case .makeRange:
            guard registers.raw[0] <= registers.raw[1] else { return .invalidRange }
            registers.resultRaw[0] = registers.raw[0]
            registers.resultRaw[1] = registers.raw[1]
        case .rangeCount:
            let span = registers.raw[1].subtractingReportingOverflow(registers.raw[0])
            let count = registers.raw[2] != 0 ? span.partialValue.addingReportingOverflow(1) : (span.partialValue, false)
            guard !span.overflow, !count.1 else { return .arithmeticOverflow }
            registers.resultRaw[0] = count.0
        case .rangeLowerBound:
            registers.resultRaw[0] = registers.raw[0]
        case .rangeUpperBound:
            registers.resultRaw[0] = registers.raw[1]
        case .checkStride:
            guard registers.raw[0] != 0 else { return .zeroStride }
        case .strideOverflows:
            registers.resultRaw[0] = registers.raw[0].addingReportingOverflow(registers.raw[1]).overflow ? 1 : 0
        case .indexSetFromIntegers:
            makeIndexSet(registers)
        case .arrayRemoveAtOffsets:
            return removeElements(atOffsets: registers)
        case .arrayMoveFromOffsets:
            return moveElements(fromOffsets: registers)
        case .trapDuplicateKeys:
            return .duplicateKeys
        case .findElement:
            findElement(registers)
        default:
            return nil
        }
        return nil
    }

    private func replace(_ slot: UnsafeMutablePointer<Ref>, with value: Ref) {
        heap.release(slot.pointee)
        slot.pointee = value
    }

    private func copiedElements(of source: UnsafeMutablePointer<ArrayObject>, indices: some Collection<Int>) -> Ref {
        let rawStride = Int(source.pointee.rawStride)
        let refStride = Int(source.pointee.refStride)
        let copy = heap.makeArray(rawStride: rawStride, refStride: refStride, capacity: indices.count)
        let target = arrayPointer(copy)
        var position = 0
        for index in indices {
            if rawStride > 0, let raw = target.pointee.raw, let sourceRaw = source.pointee.raw {
                (raw + position * rawStride).initialize(from: sourceRaw + index * rawStride, count: rawStride)
            }
            if refStride > 0, let refs = target.pointee.refs, let sourceRefs = source.pointee.refs {
                for offset in 0..<refStride {
                    let element = sourceRefs[index * refStride + offset]
                    retain(element)
                    (refs + position * refStride + offset).initialize(to: element)
                }
            }
            position += 1
        }
        target.pointee.count = position
        chargeWork(bytes: position * (rawStride + refStride) * 8)
        return copy
    }

    private func sliceArray(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        let source = arrayPointer(registers.refs[0])
        let length = registers.raw[0]
        guard length >= 0 else { return .negativeLength }
        let count = source.pointee.count
        let kept = min(length, count)
        let range: Range<Int>
        switch operation {
        case .arrayPrefix: range = 0..<kept
        case .arraySuffix: range = (count - kept)..<count
        case .arrayDropFirst: range = kept..<count
        default: range = 0..<(count - kept)
        }
        replace(registers.resultRefs, with: copiedElements(of: source, indices: range))
        return nil
    }

    private func concatenateArrays(_ registers: LibraryRegisters) -> TrapReason? {
        let first = arrayPointer(registers.refs[0])
        let second = arrayPointer(registers.refs[1])
        let firstCount = first.pointee.count
        let secondCount = second.pointee.count
        let stride = Int(first.pointee.rawStride + first.pointee.refStride) * 8
        let size = (firstCount + secondCount).multipliedReportingOverflow(by: stride)
        guard !size.overflow, size.partialValue <= remainingBytes() else { return .memoryLimitExceeded }
        let joined = copiedElements(of: first, indices: 0..<firstCount)
        let target = arrayPointer(joined)
        heap.reserve(target, capacity: firstCount + secondCount)
        let rawStride = Int(first.pointee.rawStride)
        let refStride = Int(first.pointee.refStride)
        if rawStride > 0, let raw = target.pointee.raw, let sourceRaw = second.pointee.raw {
            (raw + firstCount * rawStride).initialize(from: sourceRaw, count: secondCount * rawStride)
        }
        if refStride > 0, let refs = target.pointee.refs, let sourceRefs = second.pointee.refs {
            for index in 0..<(secondCount * refStride) {
                let element = sourceRefs[index]
                retain(element)
                (refs + firstCount * refStride + index).initialize(to: element)
            }
        }
        target.pointee.count = firstCount + secondCount
        chargeWork(bytes: secondCount * stride)
        replace(registers.resultRefs, with: joined)
        return nil
    }

    private func makeUnique(_ slot: UnsafeMutablePointer<Ref>) {
        guard slot.pointee.unsafelyUnwrapped.pointee.referenceCount > 1 else { return }
        chargeCopy(of: arrayPointer(slot.pointee))
        let copy = heap.copyArray(arrayPointer(slot.pointee))
        replace(slot, with: copy)
    }

    private func swapStorage(_ array: UnsafeMutablePointer<ArrayObject>, _ first: Int, _ second: Int) {
        let rawStride = Int(array.pointee.rawStride)
        let refStride = Int(array.pointee.refStride)
        if let raw = array.pointee.raw {
            for offset in 0..<rawStride {
                let held = raw[first * rawStride + offset]
                raw[first * rawStride + offset] = raw[second * rawStride + offset]
                raw[second * rawStride + offset] = held
            }
        }
        if let refs = array.pointee.refs {
            for offset in 0..<refStride {
                let held = refs[first * refStride + offset]
                refs[first * refStride + offset] = refs[second * refStride + offset]
                refs[second * refStride + offset] = held
            }
        }
    }

    private func shuffleArray(_ slot: UnsafeMutablePointer<Ref>) {
        makeUnique(slot)
        let array = arrayPointer(slot.pointee)
        var generator = SystemRandomNumberGenerator()
        var remaining = array.pointee.count
        while remaining > 1 {
            let chosen = Int.random(in: 0..<remaining, using: &generator)
            remaining -= 1
            if chosen != remaining {
                swapStorage(array, chosen, remaining)
            }
        }
        chargeWork(bytes: array.pointee.count * 8)
    }

    private func swapElements(_ registers: LibraryRegisters) -> TrapReason? {
        let first = registers.raw[0]
        let second = registers.raw[1]
        guard first != second else { return nil }
        let count = arrayPointer(registers.place.pointee).pointee.count
        guard first >= 0, first < count, second >= 0, second < count else { return .indexOutOfRange }
        makeUnique(registers.place)
        swapStorage(arrayPointer(registers.place.pointee), first, second)
        return nil
    }

    private func removeElements(fromStart: Bool, _ registers: LibraryRegisters) -> TrapReason? {
        let removed = registers.raw[0]
        guard removed >= 0 else { return .negativeLength }
        let count = arrayPointer(registers.place.pointee).pointee.count
        guard removed <= count else { return .removeTooMany }
        guard removed > 0 else { return nil }
        let kept = fromStart ? removed..<count : 0..<(count - removed)
        replace(registers.place, with: copiedElements(of: arrayPointer(registers.place.pointee), indices: kept))
        return nil
    }

    private func appendContents(_ registers: LibraryRegisters) -> TrapReason? {
        let other = arrayPointer(registers.refs[0])
        let added = other.pointee.count
        guard added > 0 else { return nil }
        let rawStride = Int(other.pointee.rawStride)
        let refStride = Int(other.pointee.refStride)
        let size = added.multipliedReportingOverflow(by: (rawStride + refStride) * 8)
        guard !size.overflow, size.partialValue <= remainingBytes() else { return .memoryLimitExceeded }
        let existing = arrayPointer(registers.place.pointee).pointee.count
        if registers.place.pointee.unsafelyUnwrapped.pointee.referenceCount > 1 {
            chargeCopy(of: arrayPointer(registers.place.pointee))
            replace(registers.place, with: heap.copyArray(arrayPointer(registers.place.pointee), extraCapacity: added))
        }
        let target = arrayPointer(registers.place.pointee)
        if target.pointee.capacity < existing + added {
            heap.reserve(target, capacity: max(target.pointee.capacity * 2, existing + added))
        }
        let source = arrayPointer(registers.refs[0])
        if rawStride > 0, let raw = target.pointee.raw, let sourceRaw = source.pointee.raw {
            (raw + existing * rawStride).initialize(from: sourceRaw, count: added * rawStride)
        }
        if refStride > 0, let refs = target.pointee.refs, let sourceRefs = source.pointee.refs {
            for index in 0..<(added * refStride) {
                let element = sourceRefs[index]
                retain(element)
                (refs + existing * refStride + index).initialize(to: element)
            }
        }
        target.pointee.count = existing + added
        chargeWork(bytes: size.partialValue)
        return nil
    }

    private func makeRepeatingArray(_ registers: LibraryRegisters) -> TrapReason? {
        let count = registers.raw[0]
        let rawStride = registers.raw[1]
        let refStride = registers.raw[2]
        guard count >= 0 else { return .negativeCount }
        let size = count.multipliedReportingOverflow(by: max(rawStride + refStride, 1) * 8)
        guard !size.overflow, size.partialValue <= remainingBytes() else { return .memoryLimitExceeded }
        let made = heap.makeArray(rawStride: rawStride, refStride: refStride, capacity: count)
        let array = arrayPointer(made)
        let value = registers.raw + 3
        for index in 0..<count {
            if rawStride > 0, let raw = array.pointee.raw {
                (raw + index * rawStride).initialize(from: value, count: rawStride)
            }
            if refStride > 0, let refs = array.pointee.refs {
                for offset in 0..<refStride {
                    let element = registers.refs[offset]
                    retain(element)
                    (refs + index * refStride + offset).initialize(to: element)
                }
            }
        }
        array.pointee.count = count
        chargeWork(bytes: size.partialValue)
        replace(registers.resultRefs, with: made)
        return nil
    }

    private func integers(of array: Ref) -> [Int] {
        let pointer = arrayPointer(array)
        guard let raw = pointer.pointee.raw else { return [] }
        return Array(UnsafeBufferPointer(start: raw, count: pointer.pointee.count))
    }

    private func makeIndexSet(_ registers: LibraryRegisters) {
        let sorted = Array(Set(integers(of: registers.refs[0]))).sorted()
        let made = heap.makeArray(rawStride: 1, refStride: 0, capacity: sorted.count)
        let array = arrayPointer(made)
        if let raw = array.pointee.raw {
            raw.initialize(from: sorted, count: sorted.count)
        }
        array.pointee.count = sorted.count
        chargeWork(bytes: sorted.count * 8)
        replace(registers.resultRefs, with: made)
    }

    private func removeElements(atOffsets registers: LibraryRegisters) -> TrapReason? {
        let offsets = integers(of: registers.refs[0])
        guard offsets.allSatisfy({ $0 >= 0 }) else { return .indexOutOfRange }
        let source = arrayPointer(registers.place.pointee)
        let count = source.pointee.count
        let removed = Set(offsets.filter { $0 < count })
        guard !removed.isEmpty else { return nil }
        let kept = (0..<count).filter { !removed.contains($0) }
        replace(registers.place, with: copiedElements(of: source, indices: kept))
        return nil
    }

    private func moveElements(fromOffsets registers: LibraryRegisters) -> TrapReason? {
        let offsets = integers(of: registers.refs[0])
        let destination = registers.raw[0]
        let source = arrayPointer(registers.place.pointee)
        let count = source.pointee.count
        guard destination >= 0, destination <= count, offsets.allSatisfy({ $0 >= 0 }) else { return .indexOutOfRange }
        let moved = offsets.filter { $0 < count }
        guard !moved.isEmpty else { return nil }
        let movedSet = Set(moved)
        let staying = (0..<count).filter { !movedSet.contains($0) }
        let order = staying.filter { $0 < destination } + moved + staying.filter { $0 >= destination }
        replace(registers.place, with: copiedElements(of: source, indices: order))
        return nil
    }

    private func makeRangeArray(_ registers: LibraryRegisters) -> TrapReason? {
        let lower = registers.raw[0]
        let upper = registers.raw[1]
        let isClosed = registers.raw[2] != 0
        let span = upper.subtractingReportingOverflow(lower)
        let count = isClosed ? span.partialValue.addingReportingOverflow(1) : (span.partialValue, false)
        guard !span.overflow, !count.1, count.0 >= 0 else { return .memoryLimitExceeded }
        guard count.0 <= remainingBytes() / 8 else { return .memoryLimitExceeded }
        let made = heap.makeArray(rawStride: 1, refStride: 0, capacity: count.0)
        let array = arrayPointer(made)
        if let raw = array.pointee.raw {
            for index in 0..<count.0 {
                (raw + index).initialize(to: lower + index)
            }
        }
        array.pointee.count = count.0
        chargeWork(bytes: count.0 * 8)
        replace(registers.resultRefs, with: made)
        return nil
    }
}

enum ElementKeyKind: Int {
    case raw
    case double
    case string
    case uuid
}

extension Machine {
    func findElement(_ registers: LibraryRegisters) {
        let array = arrayPointer(registers.refs[0])
        let count = array.pointee.count
        let rawStride = Int(array.pointee.rawStride)
        let refStride = Int(array.pointee.refStride)
        var found = -1
        var scanned = 0
        switch ElementKeyKind(rawValue: registers.raw[0]) ?? .raw {
        case .raw:
            if let raw = array.pointee.raw {
                let needle = registers.raw[1]
                while scanned < count {
                    if raw[scanned * rawStride] == needle { found = scanned; break }
                    scanned += 1
                }
            }
            chargeWork(bytes: scanned * 8)
        case .double:
            if let raw = array.pointee.raw {
                let needle = doubleValue(registers.raw[1])
                while scanned < count {
                    if doubleValue(raw[scanned * rawStride]) == needle { found = scanned; break }
                    scanned += 1
                }
            }
            chargeWork(bytes: scanned * 8)
        case .uuid:
            if let raw = array.pointee.raw {
                let high = registers.raw[1]
                let low = registers.raw[2]
                while scanned < count {
                    if raw[scanned * rawStride] == high, raw[scanned * rawStride + 1] == low { found = scanned; break }
                    scanned += 1
                }
            }
            chargeWork(bytes: scanned * 16)
        case .string:
            if let refs = array.pointee.refs {
                let needle = registers.string(1)
                var bytes = 0
                while scanned < count {
                    let candidate = stringValue(refs[scanned * refStride])
                    bytes += candidate.utf8.count + 8
                    if candidate == needle { found = scanned; break }
                    scanned += 1
                }
                chargeWork(bytes: bytes)
            }
        }
        registers.resultRaw[0] = found
    }
}
