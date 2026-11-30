import EngineBytecode

extension Machine {
    public func writeListEditOffsets(_ offsets: [Int]) {
        guard let slot = program.listEditOffsetsSlot, slot >= 0, slot < program.globalRefSlots else { return }
        let array = heap.makeArray(rawStride: 1, refStride: 0, capacity: offsets.count)
        let stored = arrayPointer(array)
        if let raw = stored.pointee.raw {
            for (index, offset) in offsets.enumerated() {
                raw[index] = offset
            }
            stored.pointee.count = offsets.count
        }
        heap.release(globalRefs[slot])
        globalRefs[slot] = array
    }
}
