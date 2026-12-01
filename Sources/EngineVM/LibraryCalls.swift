import EngineBytecode
import Foundation

private let bytesPerChargedStep = 256

struct LibraryRegisters {
    let resultRaw: UnsafeMutablePointer<Int>
    let resultRefs: UnsafeMutablePointer<Ref>
    let raw: UnsafeMutablePointer<Int>
    let refs: UnsafeMutablePointer<Ref>
    let place: UnsafeMutablePointer<Ref>

    func string(_ index: Int) -> String {
        stringValue(refs[index])
    }

    func double(_ index: Int) -> Double {
        doubleValue(raw[index])
    }
}

extension Machine {
    @inline(never)
    func performLibrary(
        _ instruction: Instruction,
        _ extended: Instruction,
        raw: UnsafeMutablePointer<Int>,
        refs: UnsafeMutablePointer<Ref>
    ) -> TrapReason? {
        let registers = LibraryRegisters(
            resultRaw: raw + Int(instruction.a),
            resultRefs: refs + Int(instruction.b),
            raw: raw + Int(instruction.c),
            refs: refs + Int(extended.b),
            place: refs + Int(extended.c)
        )
        guard let operation = LibraryOperation(rawValue: extended.a) else { return nil }
        if operation == .endAnimation || operation == .requestAnimation || operation == .requestPlainTransaction {
            return performTransactionOperation(operation, registers)
        }
        if operation == .nativeNavigation {
            return performNavigationOperation(registers)
        }
        if let reason = performTextOperation(operation, registers) ?? performNumberOperation(operation, registers)
            ?? performArrayOperation(operation, registers) ?? performTransactionOperation(operation, registers)
            ?? performTaskOperation(operation, registers)
            ?? performDateOperation(operation, registers) ?? performJSONOperation(operation, registers) ?? performNetworkOperation(operation, registers) {
            return reason
        }
        if let reason = performObjectOperation(operation, registers) ?? performSettingOperation(operation, registers) ?? performColorOperation(operation, registers)
            ?? performGeometryOperation(operation, registers) ?? performPathOperation(operation, registers)
            ?? performTimerOperation(operation, registers) ?? performLazyRowOperation(operation, registers) {
            return reason
        }
        if stepsUsed >= limits.maximumSteps { return .stepLimitExceeded }
        return heap.isOverLimit ? .memoryLimitExceeded : nil
    }

    func chargeWork(bytes: Int) {
        stepsUsed += bytes / bytesPerChargedStep
    }

    func chargeCopy(of array: UnsafeMutablePointer<ArrayObject>) {
        sliceCharge += array.pointee.count * (Int(array.pointee.rawStride) + Int(array.pointee.refStride)) * 8 / bytesPerChargedStep
    }

    func storeString(_ value: String, into slot: UnsafeMutablePointer<Ref>) {
        let made = heap.makeString(value)
        heap.release(slot.pointee)
        slot.pointee = made
    }

    func storeStringArray(_ values: [String], into slot: UnsafeMutablePointer<Ref>) {
        let made = heap.makeArray(rawStride: 0, refStride: 1, capacity: values.count)
        let array = arrayPointer(made)
        if let elements = array.pointee.refs {
            for (index, value) in values.enumerated() {
                (elements + index).initialize(to: heap.makeString(value))
            }
        }
        array.pointee.count = values.count
        heap.release(slot.pointee)
        slot.pointee = made
    }

    func storeOptionalString(_ value: String?, registers: LibraryRegisters) {
        if let value {
            registers.resultRaw[0] = 1
            storeString(value, into: registers.resultRefs)
        } else {
            registers.resultRaw[0] = 0
            heap.release(registers.resultRefs[0])
            registers.resultRefs[0] = nil
        }
    }

    func remainingBytes() -> Int {
        max(heap.maximumBytes - heap.liveBytes - heap.chargedBytes, 0)
    }
}

@inline(__always)
func doubleValue(_ slot: Int) -> Double {
    Double(bitPattern: UInt64(bitPattern: Int64(slot)))
}

@inline(__always)
func doubleBits(_ value: Double) -> Int {
    Int(Int64(bitPattern: value.bitPattern))
}
