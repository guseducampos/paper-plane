import EngineBytecode

private let largestPathNumber = 1e9

private func isDrawable(_ value: Double) -> Bool {
    value.isFinite && abs(value) <= largestPathNumber
}

extension Machine {
    func performPathOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .pathAppend:
            return appendPathSegment(registers)
        case .pathAppendLines:
            return appendPathLines(registers)
        default:
            return nil
        }
    }

    private func appendPathSegment(_ registers: LibraryRegisters) -> TrapReason? {
        let command = registers.raw[0]
        guard let count = PathSegmentLayout.operandCount(command) else { return .invalidPathNumber }
        var numbers = [Double(command)]
        numbers.reserveCapacity(count + 1)
        for operand in 0..<count {
            if PathSegmentLayout.isFlag(command, operand: operand) {
                numbers.append(Double(registers.raw[1 + operand] != 0 ? 1 : 0))
                continue
            }
            let value = registers.double(1 + operand)
            guard isDrawable(value) else { return .invalidPathNumber }
            numbers.append(value)
        }
        return appendPathNumbers(numbers, to: registers.place)
    }

    private func appendPathLines(_ registers: LibraryRegisters) -> TrapReason? {
        let points = arrayPointer(registers.refs[0])
        let count = points.pointee.count
        guard count * 2 + 2 <= maximumPathNumbers else { return .pathTooLarge }
        var numbers = [13, Double(count)]
        numbers.reserveCapacity(count * 2 + 2)
        if count > 0, let raw = points.pointee.raw {
            let stride = Int(points.pointee.rawStride)
            for index in 0..<count {
                for coordinate in 0..<2 {
                    let value = doubleValue(raw[index * stride + coordinate])
                    guard isDrawable(value) else { return .invalidPathNumber }
                    numbers.append(value)
                }
            }
        }
        return appendPathNumbers(numbers, to: registers.place)
    }

    private func appendPathNumbers(_ numbers: [Double], to place: UnsafeMutablePointer<Ref>) -> TrapReason? {
        let existing = arrayPointer(place.pointee).pointee.count
        guard existing + numbers.count <= maximumPathNumbers else { return .pathTooLarge }
        guard numbers.count * 8 <= remainingBytes() else { return .memoryLimitExceeded }
        if existing == 0, arrayPointer(place.pointee).pointee.rawStride != 1 {
            let made = heap.makeArray(rawStride: 1, refStride: 0, capacity: numbers.count)
            heap.release(place.pointee)
            place.pointee = made
        } else if place.pointee.unsafelyUnwrapped.pointee.referenceCount > 1 {
            chargeCopy(of: arrayPointer(place.pointee))
            let copy = heap.copyArray(arrayPointer(place.pointee), extraCapacity: numbers.count)
            heap.release(place.pointee)
            place.pointee = copy
        }
        let target = arrayPointer(place.pointee)
        if target.pointee.capacity < existing + numbers.count {
            heap.reserve(target, capacity: max(target.pointee.capacity * 2, existing + numbers.count))
        }
        guard let raw = target.pointee.raw, target.pointee.rawStride == 1 else { return .invalidViewArgument }
        for (offset, value) in numbers.enumerated() {
            (raw + existing + offset).initialize(to: doubleBits(value))
        }
        target.pointee.count = existing + numbers.count
        chargeWork(bytes: numbers.count * 8)
        return nil
    }
}
