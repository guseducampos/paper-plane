import EngineBytecode

extension Machine {
    @inline(never)
    func moveReferenceRange(_ refs: UnsafeMutablePointer<Ref>, to target: Int, from source: Int, count: Int) {
        if target <= source {
            for offset in 0..<count {
                let value = refs[source + offset]
                retain(value)
                heap.release(refs[target + offset])
                refs[target + offset] = value
            }
        } else {
            for offset in (0..<count).reversed() {
                let value = refs[source + offset]
                retain(value)
                heap.release(refs[target + offset])
                refs[target + offset] = value
            }
        }
    }

    @inline(never)
    func takeReferenceRange(_ refs: UnsafeMutablePointer<Ref>, to target: Int, from source: Int, count: Int) {
        if target <= source {
            for offset in 0..<count where target + offset != source + offset {
                let value = refs[source + offset]
                refs[source + offset] = nil
                heap.release(refs[target + offset])
                refs[target + offset] = value
            }
        } else {
            for offset in (0..<count).reversed() {
                let value = refs[source + offset]
                refs[source + offset] = nil
                heap.release(refs[target + offset])
                refs[target + offset] = value
            }
        }
    }

    @inline(never)
    func clearReferenceRange(_ refs: UnsafeMutablePointer<Ref>, from start: Int, count: Int) {
        for index in start..<(start + count) {
            heap.release(refs[index])
            refs[index] = nil
        }
    }

    @inline(never)
    func makeClosure(into slot: UnsafeMutablePointer<Ref>, function: Int, layout layoutIndex: Int, raw: UnsafeMutablePointer<Int>, refs: UnsafeMutablePointer<Ref>) -> Bool {
        let layout = program.captureLayouts[layoutIndex]
        let closure = heap.makeStorage(function: Int32(function), rawCount: layout.rawSources.count, refCount: layout.refSources.count)
        let storage = storagePointer(closure)
        let storageRaw = storage.rawSlots
        for (index, source) in layout.rawSources.enumerated() {
            storageRaw[index] = raw[Int(source)]
        }
        let storageRefs = storage.refSlots
        for (index, source) in layout.refSources.enumerated() {
            let value = refs[Int(source)]
            retain(value)
            storageRefs[index] = value
        }
        heap.release(slot.pointee)
        slot.pointee = closure
        return !heap.isOverLimit
    }

    @inline(never)
    func arrayContainsString(_ reference: Ref, _ needleReference: Ref) -> Int {
        let array = arrayPointer(reference)
        guard let elements = array.pointee.refs else { return 0 }
        let needle = stringValue(needleReference)
        for index in 0..<array.pointee.count where stringValue(elements[index]) == needle {
            return 1
        }
        return 0
    }

    @inline(never)
    func concatenate(into slot: UnsafeMutablePointer<Ref>, _ parts: UnsafeMutablePointer<Ref>, count: Int) -> Bool {
        var joined = ""
        for index in 0..<count {
            joined += stringValue(parts[index])
        }
        let value = heap.makeString(joined)
        heap.release(slot.pointee)
        slot.pointee = value
        return !heap.isOverLimit
    }

    @inline(never)
    func stringsEqual(_ first: Ref, _ second: Ref) -> Int {
        stringValue(first) == stringValue(second) ? 1 : 0
    }

    @inline(never)
    func stringIsLess(_ first: Ref, _ second: Ref) -> Int {
        stringValue(first) < stringValue(second) ? 1 : 0
    }

    @inline(never)
    func characterCount(of string: Ref) -> Int {
        stringValue(string).count
    }

    @inline(never)
    func stringIsEmpty(_ string: Ref) -> Int {
        stringValue(string).isEmpty ? 1 : 0
    }

    @inline(never)
    func storeUppercased(_ string: Ref, into slot: UnsafeMutablePointer<Ref>) {
        storeString(stringValue(string).uppercased(), into: slot)
    }

    @inline(never)
    func storeLowercased(_ string: Ref, into slot: UnsafeMutablePointer<Ref>) {
        storeString(stringValue(string).lowercased(), into: slot)
    }

    @inline(never)
    func string(_ string: Ref, hasPrefix prefix: Ref) -> Int {
        stringValue(string).hasPrefix(stringValue(prefix)) ? 1 : 0
    }

    @inline(never)
    func string(_ string: Ref, hasSuffix suffix: Ref) -> Int {
        stringValue(string).hasSuffix(stringValue(suffix)) ? 1 : 0
    }

    @inline(never)
    func describe(_ descriptorIndex: Int, into slot: UnsafeMutablePointer<Ref>, raw: UnsafeMutablePointer<Int>, refs: UnsafeMutablePointer<Ref>) {
        var text = ""
        appendDescription(of: program.descriptors[descriptorIndex], raw: raw, refs: refs, debug: false, to: &text)
        storeString(text, into: slot)
    }
}
